"""The lobby and the passage of Hale Memorial.

Fronts face +Z. The admissions desk is half an ellipse, open toward the wall behind it.
What stands on it is placed with `on_desk`. front_*.gd in game/props/hospital makes
everything that moves, and data/hospital/front.json has the words.
"""
from hospital_kit import *

CLOTH = "#1c3a8c r0.9"
SOIL = "#2a1d14 r1"
DARK = "#2b2421 r0.6"
CEILING = 3.5
KINDS = {}


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    return sorted(boxes, key=lambda q: (q.get("shape", "box") not in ("box", "cylinder"), "turn" in q))


def add(kind, boxes, script=None, **more):
    KINDS["hospital_front_" + kind] = prop(clean(boxes), script=script and "hospital/front_" + script, **more)


def flat(points, low, high, mat):
    """An outline seen from above, as [x, z], between two heights."""
    near, far = min(p[1] for p in points), max(p[1] for p in points)
    deep = far - near
    return prism([[p[0], p[1] - near] for p in points], high - low, 0, (low + high) / 2 - deep / 2, (near + far) / 2, mat, turn=[90, 0, 0])


def hoop(r, thick, x, y, z, mat, n=28, upright=False):
    ring = [[r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n)] for i in range(n + 1)]
    return tube([[a, c, 0] if upright else [a, 0, c] for a, c in ring], thick, mat, x, y, z)


# The admissions desk

WIDE, DEEP, TOP = 1.85, 2.1, 1.04
DESK = (4.65, 8.0)  # The middle of its open side. It faces north.


def bow(inset, start=0.0, end=180.0, n=30):
    a, c = WIDE - inset, DEEP - inset
    return [[a * math.cos(math.radians(start + (end - start) * i / n)), c * math.sin(math.radians(start + (end - start) * i / n))] for i in range(n + 1)]


def band(outer, inner, low, high, mat, start=0.0, end=180.0):
    return flat(bow(outer, start, end) + bow(inner, start, end)[::-1], low, high, mat)


def on_desk(angle, inset=0.32, inward=False):
    """World x, z and yaw of a place on the desk. 0 degrees is its west end, 90 its front."""
    t = math.radians(angle)
    x, z = (WIDE - inset) * math.cos(t), (DEEP - inset) * math.sin(t)
    nx, nz = math.cos(t) / (WIDE - inset), math.sin(t) / (DEEP - inset)
    return DESK[0] - x, DESK[1] - z, round(math.degrees(math.atan2(-nx, -nz)) + (180 if inward else 0), 1)


def desk():
    q = [band(0.02, 0.64, TOP - 0.045, TOP - 0.004, BIRCH), band(0.012, 0.03, TOP - 0.04, TOP - 0.01, STEEL), band(0.63, 0.645, TOP - 0.04, TOP - 0.01, STEEL)]
    q += [band(0.07, 0.6, TOP - 0.004, TOP, OXBLOOD)]  # Linoleum let into the top.
    q += [band(0.12, 0.15, 0.14, TOP - 0.045, BIRCH), band(0.17, 0.2, 0, 0.14, "#1d1a18 r0.5"), band(0.105, 0.125, 0.14, 0.165, STEEL)]
    q += [band(0.108, 0.125, 0.86, 0.885, STEEL), band(0.112, 0.125, 0.895, 0.935, COBALT), band(0.108, 0.125, 0.945, 0.97, STEEL)]
    # Reeds of birch all along the front, like the edge of a coin.
    for i in range(61):
        t = math.radians(3 + i * 2.9)
        q.append(cyl(0.042, 0.67, (WIDE - 0.125) * math.cos(t), 0.18, (DEEP - 0.125) * math.sin(t), BIRCH))
    q += [band(0.15, 0.58, 0.5, 0.525, BIRCH), band(0.15, 0.56, 0.02, 0.045, BIRCH)]
    q += [b(0.5, TOP - 0.05, 0.03, side * (WIDE - 0.38), 0, 0.02, BIRCH) for side in (-1, 1)]
    for i in range(12):  # Solid all the way round.
        t = math.radians(7.5 + i * 15)
        x, z = (WIDE - 0.33) * math.cos(t), (DEEP - 0.33) * math.sin(t)
        way = math.degrees(math.atan2(math.cos(t) / WIDE, math.sin(t) / DEEP))
        q.append({**hit(0.6, TOP, 0.58, x, 0, z), "turn": [0, rn(way), 0]})
    for x, z, turn, mat in ((-0.95, 1.2, 38, COBALT), (-0.75, 1.42, 30, CREAM), (0.9, 1.25, -36, CREAM)):  # Files on the shelf
        q += [{**b(0.07, 0.3, 0.24, x + i * 0.075, 0.525, z + i * 0.02, mat if i != 1 else OXBLOOD), "turn": [0, turn, 0]} for i in range(3)]
    add("desk", q)
    add("letters", [b(2.1, 0.014, 0.014, 0, 0.008, 0.012, STEEL), b(1.1, 0.014, 0.014, 0, -0.252, 0.012, STEEL)] + [b(0.014, 0.014, 0.02, x, y, 0.0, STEEL) for x in (-0.5, 0.5) for y in (0.008, -0.252)], script="letters")
    add("words", [], script="letters")
    q = [lathe([[0, 0], [0.085, 0], [0.09, 0.012], [0.03, 0.03], [0.014, 0.05], [0.012, 0.3], [0.05, 0.315], [0.055, 0.335], [0, 0.335]], 0, 0, 0, STEEL)]
    q += [sph(0.21, 0.2, 0.21, 0, 0.325, 0, OPAL, 24), hit(0.12, 0.5, 0.12, 0, 0, 0)]
    add("lamp", q, merge=True)
    # A swivel chair for whoever is on nights
    q = [cyl(0.05, 0.36, 0, 0.08, 0, STEEL), rb(0.46, 0.09, 0.44, 0, 0.42, 0, LEATHER, 0.035), rb(0.4, 0.3, 0.06, 0, 0.66, -0.2, LEATHER, 0.028), tube([[0, 0, 0], [0, 0.02, -0.12], [0, 0.32, -0.13]], 0.014, STEEL, 0, 0.42, -0.12), hit(0.42, 0.5, 0.42, 0, 0, 0)]
    for i in range(5):
        a = math.tau * i / 5
        q += [tube([[0, 0.07, 0], [math.sin(a) * 0.25, 0.035, math.cos(a) * 0.25]], 0.013, STEEL, 0, 0.03, 0), sph(0.05, 0.05, 0.05, math.sin(a) * 0.25, 0, math.cos(a) * 0.25, RUBBER, 10)]
    add("chair", q, seats=[{"at": [0, 0.51, 0.02], "size": [0.5, 0.95, 0.5]}])


def rb(w, h, d, x, y, z, mat, r=0.01, **more):
    return b(w, h, d, x, y, z, mat, r=r, **more)


def desk_things():
    q = [b(0.27, 0.008, 0.36, 0, 0, 0, "#5b3a22 r0.6", r=0.003), rb(0.1, 0.012, 0.03, 0, 0.008, -0.165, STEEL, 0.004)]
    add("form", q, script="form")
    add("bell", [cyl(0.105, 0.012, 0, 0, 0, "#1d1a18 r0.4"), cyl(0.016, 0.02, 0, 0.012, 0, STEEL)], script="bell")
    q = [rb(0.52, 0.018, 0.38, 0, 0, 0, OXBLOOD, 0.006), b(0.245, 0.02, 0.35, -0.125, 0.017, 0, PAPER, r=0.008), b(0.245, 0.02, 0.35, 0.125, 0.017, 0, PAPER, r=0.008), b(0.012, 0.003, 0.42, 0.02, 0.037, 0.02, COBALT)]
    q += [b(0.04, 0.02, 0.04, x, -0.0005, z, BRASS) for x in (-0.24, 0.24) for z in (-0.17, 0.17)]
    add("ledger", q, script="ledger")
    q = [rb(0.3, 0.02, 0.2, 0, 0, 0, BIRCH, 0.006), {**rb(0.3, 0.4, 0.014, 0, 0.012, -0.045, BIRCH, 0.005), "turn": [-14, 0, 0]}, rb(0.3, 0.018, 0.03, 0, 0.018, 0.028, BIRCH, 0.005)]
    add("easel", q, script="chart_easel")
    # The typewriter that types from a punched tape
    q = [rb(0.5, 0.07, 0.44, 0, 0, 0, COBALT, 0.025), rb(0.5, 0.12, 0.2, 0, 0.05, -0.1, COBALT, 0.035), rb(0.4, 0.05, 0.07, 0, 0.115, 0.02, "#1d1a18 r0.5", 0.012), b(0.46, 0.012, 0.012, 0, 0.072, 0.212, STEEL)]
    q += [rb(0.13, 0.12, 0.16, 0.325, 0, -0.08, COBALT, 0.02), cyl(0.1, 0.02, 0.325, 0.18, -0.1, STEEL, turn=FLAT), cyl(0.07, 0.026, 0.325, 0.16, 0.0, "#d9c891 r0.9", turn=FLAT), hit(0.62, 0.2, 0.42, 0.05, 0, 0)]
    add("typewriter", q, script="typewriter")


def behind():
    q = [b(1.7, 0.02, 0.22, 0, y, 0.11, BIRCH) for y in (0, 0.23, 0.46, 0.69)] + [b(0.02, 0.69, 0.22, -0.84 + i * 0.24, 0.01, 0.11, BIRCH) for i in range(8)] + [b(1.7, 0.7, 0.01, 0, 0, 0.005, BIRCH), rb(1.78, 0.03, 0.26, 0, 0.71, 0.12, BIRCH), hit(1.7, 0.7, 0.2, 0, 0, 0.1)]
    for i in range(7):
        for j in range(3):
            x = -0.72 + i * 0.24
            q += [b(0.07, 0.022, 0.004, x, 0.0 + j * 0.23, 0.222, STEEL)]
            for k in range((i * 5 + j * 3) % 4):
                q.append({**b(0.2, 0.006, 0.17, x, 0.024 + j * 0.23 + k * 0.012, 0.1, [PAPER, "#d8cba0 r0.9", LINEN][(i + k) % 3]), "turn": [0, (i * 7 + k * 5) % 9 - 4, 0]})
    add("pigeonholes", q)
    q = [b(0.62, 0.42, 0.02, 0, 0, 0.01, BIRCH), b(0.62, 0.02, 0.24, 0, 0, 0.12, BIRCH), b(0.62, 0.02, 0.24, 0, 0.4, 0.12, BIRCH), b(0.02, 0.42, 0.24, -0.3, 0, 0.12, BIRCH), b(0.02, 0.42, 0.24, 0.3, 0, 0.12, BIRCH), hit(0.62, 0.42, 0.2, 0, 0, 0.1)]
    add("lost", q, script="lost")


def directory():
    q = [rb(2.0, 1.5, 0.03, 0, 0, 0.02, ENAMEL, 0.012), rb(1.94, 1.44, 0.03, 0, 0.03, 0.023, COBALT, 0.01), b(1.8, 0.008, 0.004, 0, 1.12, 0.039, ENAMEL)]
    q += [cyl(0.02, 0.012, x, y, 0.036, STEEL, turn=FLAT) for x in (-0.94, 0.94) for y in (0.05, 1.43)]
    q += [b(0.84, 0.002, 0.002, x, 0.905 - i * 0.165, 0.039, "#6f84c4 r0.4") for i in range(5) for x in (-0.46, 0.46)]
    add("directory", q, script="directory")


def seats():
    # A long bench: birch slats, leather cushions, chrome legs
    q = [b(1.9, 0.03, 0.05, 0, 0.31, z, BIRCH) for z in (-0.2, 0.2)] + [rb(0.6, 0.09, 0.52, -0.62 + i * 0.62, 0.36, 0.02, LEATHER, 0.035) for i in range(3)]
    q += [b(1.88, 0.05, 0.022, 0, 0.55 + i * 0.085, -0.245 - i * 0.014, BIRCH, r=0.008) for i in range(4)]
    for x in (-0.94, 0.94):
        q += [tube([[0, 0, 0.24], [0, 0.6, 0.24], [0, 0.64, 0.2], [0, 0.64, -0.2]], 0.014, STEEL, x, 0, 0), tube([[0, 0, -0.2], [0, 0.4, -0.22], [0, 0.86, -0.31]], 0.014, STEEL, x, 0, 0), rb(0.05, 0.03, 0.4, x, 0.64, 0.02, BIRCH, 0.012)]
        q += [tube([[0, 0.3, 0.24], [0, 0.3, -0.21]], 0.011, STEEL, x, 0, 0)]
    q += [hit(1.9, 0.44, 0.5, 0, 0, 0), hit(1.9, 0.9, 0.06, 0, 0, -0.29)]
    add("bench", q, seats=[{"at": [-0.62 + i * 0.62, 0.45, 0.04], "size": [0.6, 0.9, 0.6]} for i in range(3)])
    # An armchair on one bent chrome tube each side
    q = [rb(0.52, 0.11, 0.54, 0, 0.33, 0.01, LEATHER, 0.04), {**rb(0.52, 0.5, 0.1, 0, 0.42, -0.27, LEATHER, 0.04), "turn": [-12, 0, 0]}, hit(0.6, 0.42, 0.56, 0, 0, 0), hit(0.6, 0.85, 0.08, 0, 0, -0.3)]
    q += [sph(0.02, 0.02, 0.012, x, 0.62, -0.2, LEATHER, 8) for x in (-0.13, 0.13)]
    for x in (-0.3, 0.3):
        q += [tube([[0, 0.015, -0.3], [0, 0.015, 0.27], [0, 0.04, 0.31], [0, 0.56, 0.31], [0, 0.6, 0.27], [0, 0.6, -0.2], [0, 0.36, -0.3]], 0.0145, STEEL, x, 0, 0), rb(0.055, 0.03, 0.4, x, 0.607, 0.05, BIRCH, 0.012)]
    q += [tube([[-0.3, 0, 0], [0.3, 0, 0]], 0.012, STEEL, 0, 0.33, z) for z in (-0.2, 0.2)] + [tube([[-0.3, 0, 0], [0.3, 0, 0]], 0.0145, STEEL, 0, 0.015, -0.3)]
    add("armchair", q, seats=[{"at": [0, 0.44, 0.04], "size": [0.6, 0.85, 0.6]}])
    q = [lathe([[0, 0], [0.5, 0], [0.52, 0.012], [0.52, 0.028], [0.5, 0.04], [0, 0.04]], 0, 0.42, 0, BIRCH, sides=36), lathe([[0.515, 0], [0.526, 0.004], [0.526, 0.018], [0.515, 0.022]], 0, 0.429, 0, STEEL, sides=36), cyl(0.5, 0.02, 0, 0.2, 0, BIRCH), hit(0.8, 0.44, 0.8, 0, 0, 0)]
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        q.append(tube([[math.sin(a) * 0.4, 0, math.cos(a) * 0.4], [math.sin(a) * 0.24, 0.21, math.cos(a) * 0.24], [math.sin(a) * 0.36, 0.42, math.cos(a) * 0.36]], 0.013, STEEL))
    add("low_table", q)
    add("rug", [flat([[x * 1.55, z * 1.25] for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 0, 0.006, "#17307f r0.98"), flat([[x * 1.47, z * 1.17] for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 0.004, 0.0085, "#c9b98c r0.98"), flat([[x * 1.42, z * 1.12] for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 0.006, 0.011, "#1b2c66 r0.98")], merge=True)


def flowers():
    """The counter, its canopy and the steps of buckets. front_flowers.gd fills them."""
    q = [b(2.1, 0.8, 0.03, 0, 0.1, 0.6, BIRCH), b(2.04, 0.1, 0.5, 0, 0, 0.36, "#1d1a18 r0.5"), rb(2.2, 0.04, 0.62, 0, 0.9, 0.36, BIRCH, 0.015), b(2.21, 0.016, 0.63, 0, 0.912, 0.36, STEEL, r=0.006)]
    q += [b(0.03, 0.8, 0.5, x, 0.1, 0.36, BIRCH) for x in (-1.035, 0, 1.035)] + [b(2.04, 0.02, 0.48, 0, 0.48, 0.36, BIRCH)] + [b(0.045, 0.74, 0.02, -0.99 + i * 0.099, 0.13, 0.622, [ENAMEL, COBALT][i % 2]) for i in range(21)]
    q += [b(2.1, 0.03, 0.03, 0, y, 0.622, STEEL) for y in (0.1, 0.872)] + [rb(1.1, 0.12, 0.016, 0, 0.64, 0.632, ENAMEL, 0.005)] + [hit(2.2, 0.94, 0.56, 0, 0, 0.36)]
    # Steps against the wall
    q += [b(2.1, 0.02, 0.36, 0, 0.3, -0.92, BIRCH), b(2.1, 0.3, 0.02, 0, 0, -0.75, BIRCH), b(2.1, 0.02, 0.2, 0, 0.72, -1.0, BIRCH), b(2.1, 0.42, 0.02, 0, 0.3, -0.91, BIRCH), hit(2.1, 0.32, 0.36, 0, 0, -0.92), hit(2.1, 0.74, 0.2, 0, 0, -1.0)]
    # Posts and a striped canopy
    q += [cyl(0.034, 2.32, x, 0, z, STEEL) for x in (-1.06, 1.06) for z in (0.62, -1.04)]
    for i in range(14):
        x, mat = -1.105 + 0.085 + i * 0.17, ["#e9e0c8 r0.95", CLOTH][i % 2]
        q += [{**b(0.17, 0.012, 1.86, x, 2.48, -0.14, mat), "turn": [9, 0, 0]}, b(0.17, 0.13, 0.012, x, 2.2, 0.785, mat), cyl(0.17, 0.0115, x, 2.115, 0.785, mat, turn=FLAT)]
    q += [b(2.38, 0.02, 0.02, 0, 2.325, 0.775, STEEL), b(1.6, 0.03, 0.05, 0, 2.3, 0.3, STEEL), b(1.5, 0.025, 0.035, 0, 2.28, 0.3, OPAL)]
    add("flowers", q, script="flowers")
    q = [b(0.44, 0.02, 0.24, 0, 0, 0, BIRCH, r=0.006)] + [{**b(0.42, 0.15, 0.008, 0, 0.015 + i * 0.035, 0.06 - i * 0.075, BIRCH), "turn": [-16, 0, 0]} for i in range(3)] + [b(0.012, 0.13 + 0.03, 0.22, x, 0.01, 0, BIRCH) for x in (-0.216, 0.216)]
    add("cards", q, script="cards")
    q = [rb(0.42, 0.02, 0.3, 0, 0, 0, "#8a6a3a r0.9", 0.008)] + [tube([[-0.2, 0, -0.14], [0.2, 0, -0.14], [0.21, 0, 0.14], [-0.21, 0, 0.14], [-0.2, 0, -0.14]], 0.008, ["#9a7844 r0.9", "#7c5c30 r0.9"][i % 2], 0, 0.025 + i * 0.014, 0) for i in range(7)]
    q += [tube([[-0.2, 0.0, 0], [-0.17, 0.15, 0], [0, 0.22, 0], [0.17, 0.15, 0], [0.2, 0, 0]], 0.009, "#7c5c30 r0.9", 0, 0.1, 0)]
    add("post", q, script="post")
    add("vase", [], script="vase")


def walls_and_corners():
    # The telephone corner: a birch hood with a seat
    q = [b(0.94, 2.1, 0.03, 0, 0, -0.45, BIRCH), b(0.03, 2.1, 0.86, -0.455, 0, -0.03, BIRCH), b(0.03, 2.1, 0.86, 0.455, 0, -0.03, BIRCH), rb(1.0, 0.09, 0.98, 0, 2.1, 0, BIRCH, 0.02), b(1.01, 0.02, 0.99, 0, 2.115, 0, STEEL), rb(0.8, 0.16, 0.02, 0, 2.19, 0.44, COBALT, 0.006)]
    q += [b(0.86, 0.02, 0.8, 0, 2.08, 0, "#e9e0c8 r0.9"), cyl(0.26, 0.03, 0, 2.05, 0.08, OPAL), hit(0.94, 2.1, 0.05, 0, 0, -0.44), hit(0.05, 2.1, 0.86, -0.45, 0, 0), hit(0.05, 2.1, 0.86, 0.45, 0, 0)]
    q += [cyl(0.05, 0.03, x, 0, z, STEEL) for x in (-0.44, 0.44) for z in (0.38,)] + [cyl(0.022, 0.44, 0.22, 0, -0.2, STEEL), rb(0.36, 0.05, 0.34, 0.22, 0.44, -0.24, LEATHER, 0.02), hit(0.34, 0.48, 0.32, 0.22, 0, -0.24)]
    add("booth", q, seats=[{"at": [0.22, 0.5, -0.2], "size": [0.38, 0.8, 0.4]}])
    q = [rb(0.24, 0.42, 0.1, 0, 0, 0.05, "#1a1817 r0.25", 0.03), b(0.18, 0.1, 0.006, 0, 0.03, 0.1, STEEL, r=0.002), cyl(0.16, 0.012, 0, 0.21, 0.1, ENAMEL, turn=FLAT)]
    add("telephone", q, script="telephone")
    # A drinking fountain
    q = [lathe([[0, 0], [0.15, 0], [0.16, 0.03], [0.09, 0.09], [0.075, 0.5], [0.11, 0.62], [0.13, 0.66], [0, 0.66]], 0, 0, 0.22, ENAMEL), lathe([[0, 0.02], [0.1, 0.01], [0.18, 0.05], [0.225, 0.14], [0.235, 0.18], [0.225, 0.19], [0.21, 0.16], [0.16, 0.08], [0, 0.055]], 0, 0.64, 0.24, ENAMEL, sides=32)]
    q += [lathe([[0.232, 0], [0.24, 0.006], [0.232, 0.014]], 0, 0.812, 0.24, COBALT, sides=32), cyl(0.045, 0.006, 0, 0.7, 0.24, STEEL), tube([[0, 0, 0.02], [0, 0.16, 0.02], [0, 0.2, 0.05], [0, 0.2, 0.09]], 0.013, STEEL, 0, 0.72, 0), rb(0.34, 0.5, 0.03, 0, 0.62, 0.015, ENAMEL, 0.012), hit(0.36, 0.8, 0.4, 0, 0, 0.22)]
    add("fountain", q, script="fountain")
    q = [cyl(0.3, 0.02, 0, 0, 0, IRON), hoop(0.135, 0.008, 0, 0.52, 0, BRASS, 24), hoop(0.135, 0.006, 0, 0.27, 0, BRASS, 24), hit(0.26, 0.55, 0.26, 0, 0, 0)] + [tube([[math.cos(a) * 0.135, 0, math.sin(a) * 0.135], [math.cos(a) * 0.135, 0.52, math.sin(a) * 0.135]], 0.006, BRASS) for a in [math.tau * i / 8 for i in range(8)]]
    add("umbrellas", q, script="umbrellas")
    pot = [lathe([[0, 0], [0.17, 0], [0.19, 0.02], [0.225, 0.36], [0.24, 0.38], [0.225, 0.4], [0.205, 0.38], [0.2, 0.33], [0, 0.33]], 0, 0, 0, ENAMEL, sides=30), lathe([[0.221, 0], [0.2265, 0.02], [0.224, 0.04]], 0, 0.29, 0, COBALT, sides=30), cyl(0.39, 0.01, 0, 0.325, 0, SOIL), hit(0.42, 0.9, 0.42, 0, 0, 0)]
    tree = "pachira_aquatica_01"  # A file of four trees, two meters apart
    for name, part, x, scale in (("plant", "b", 0, 0.9), ("plant_low", "c", -1.9785, 1.1)):
        add(name, pot, models=[model(tree, x * scale, 0.32, 0, scale=scale, only=[f"{tree}_bark_{part}", f"{tree}_leaves_{part}"])])


def crossing():
    """The brass and enamel let into the lobby's floor, and the glass over it."""
    q = []
    for r, wide, mat in ((1.5, 0.03, BRASS), (1.1, 0.02, BRASS)):
        q.append(lathe([[r, 0], [r, 0.003], [r - wide, 0.003]], 0, 0, 0, mat, sides=64))
    for i in range(4):  # The Hale cross
        a = math.pi / 2 * i
        c, d = round(math.cos(a)), round(math.sin(a))
        turn = lambda p: [p[0] * c - p[1] * d, p[0] * d + p[1] * c]
        for grow, high, mat in ((0.035, 0.002, BRASS), (0, 0.004, "#17307f r0.4")):
            arm = [[-0.24 - grow, 0.86 + grow], [-0.1 - grow, 0.1 - grow * 0], [0.1 + grow, 0.1], [0.24 + grow, 0.86 + grow]]
            q.append(flat([turn(p) for p in arm], 0, high, mat))
    q += [cyl(0.46, 0.004, 0, 0, 0, BRASS), cyl(0.4, 0.006, 0, 0, 0, "#17307f r0.4")]
    add("medallion", q, script="medallion", merge=True)
    line = lambda pts, w=0.022: [strip(a, c, w) for a, c in zip(pts, pts[1:])]
    add("lines", line([[0, -1.5], [0, -3.35]]) + line([[0, 1.5], [0, 4.2]]) + line([[-1.41, 0.52], [-2.4, 1.5], [-7.9, 1.5]]) + line([[1.41, -0.52], [1.8, -0.9], [7.9, -0.9]]) + line([[-1.0, 1.12], [-2.9, 3.02], [-5.8, 3.02], [-5.8, 4.2]])
        + line([[-1.2, -0.9], [-1.95, -1.65], [-5.8, -1.65], [-6.7, -2.55], [-7.9, -2.55]]) + line([[2.6, -0.9], [2.9, -0.6], [6.6, -0.6], [7.2, 0], [7.2, 2.9], [7.9, 2.9]]), merge=True)
    # The glass in the ceiling. front_laylight.gd lights the panes.
    q = [b(w, 0.1, d, x, -0.1, z, BRASS) for w, d, x, z in ((3.7, 0.06, 0, -1.22), (3.7, 0.06, 0, 1.22), (0.06, 2.5, -1.82, 0), (0.06, 2.5, 1.82, 0))]
    q += [b(0.02, 0.05, 2.4, -1.3 + i * 0.52, -0.07, 0, BRASS) for i in range(6)] + [b(3.6, 0.05, 0.02, 0, -0.07, -0.72 + i * 0.48, BRASS) for i in range(4)] + [b(3.9, 0.03, 2.7, 0, -0.025, 0, "#d9c9a0 r0.8")]
    add("laylight", q, script="laylight")


def strip(a, c, w):
    long = math.hypot(c[0] - a[0], c[1] - a[1]) + w * 0.4
    o = b(long, 0.003, w, (a[0] + c[0]) / 2, 0, (a[1] + c[1]) / 2, BRASS)
    turn = -math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))
    if abs(turn) > 0.01:
        o["turn"] = [0, rn(turn), 0]
    return o


def passage():
    q = [rb(0.6, 0.62, 0.05, 0, 1.0, 0.02, STEEL, 0.012), b(0.5, 0.52, 0.006, 0, 1.05, 0.044, "#0c0b0a r1"), hit(0.6, 0.62, 0.05, 0, 1.0, 0.02), rb(0.44, 0.075, 0.012, 0, 1.68, 0.008, COBALT, 0.004)]
    add("chute", q, script="chute")
    q = [tube([[x, 0.1, -0.24], [x, 0.98, -0.24], [x, 1.0, -0.2], [x, 1.0, 0.2], [x, 0.98, 0.24], [x, 0.1, 0.24]], 0.012, STEEL) for x in (-0.42, 0.42)]
    q += [b(0.86, 0.02, 0.48, 0, y, 0, STEEL) for y in (0.16, 0.52, 0.88)] + [hit(0.88, 1.0, 0.5, 0, 0, 0)] + [cyl(0.09, 0.03, x, 0.0, z, RUBBER, turn=[0, 0, 90]) for x in (-0.42, 0.42) for z in (-0.22, 0.22)]
    for shelf, y in enumerate((0.18, 0.54)):
        for col in range(3):
            for k in range(5 - (col + shelf) % 2):
                q.append(rb(0.25, 0.048, 0.4, -0.27 + col * 0.27, y + k * 0.05, 0, [LINEN, "#d9d3c2 r0.95", LINEN, "#c9d0e0 r0.95"][(k + col) % 4], 0.018))
    add("linen", q, script="linen")
    q = [rb(1.2, 0.12, 0.025, 0, 1.62, 0.013, BIRCH, 0.01), b(1.2, 0.018, 0.2, 0, 1.8, 0.1, BIRCH, r=0.006)]
    for i in range(6):
        q += [tube([[0, 0.0, 0.02], [0, -0.03, 0.055], [0, 0.0, 0.085]], 0.007, BRASS, -0.5 + i * 0.2, 1.66, 0), sph(0.022, 0.022, 0.022, -0.5 + i * 0.2, 1.655, 0.085, BRASS, 10), cyl(0.04, 0.006, -0.5 + i * 0.2, 1.65, 0.026, BRASS, turn=FLAT)]
    add("hooks", q, script="hooks")
    add("polisher", [hit(0.4, 0.6, 0.4, 0, 0, 0)], script="polisher")
    add("wheelchair", [], script="wheelchair")
    add("gurney", [], script="gurney")
    add("rolling_place", [rb(0.42, 0.24, 0.012, 0, 0, 0.006, ENAMEL, 0.005), rb(0.4, 0.22, 0.012, 0, 0.01, 0.0075, COBALT, 0.005)], script="notice")
    add("lights", globe(0, 0, 0, drop=0.55, size=0.38), merge=True)


for build in (desk, desk_things, behind, directory, seats, flowers, walls_and_corners, crossing, passage):
    build()


def put(id_, kind, x, z, yaw=0, y=None, **more):
    return P("front_" + id_, "hospital_front_" + kind, x, z, yaw, y, **more)


def at_desk(id_, kind, angle, inset=0.32, turn=0, **more):
    x, z, yaw = on_desk(angle, inset)
    return put(id_, kind, x, z, round(yaw + turn, 1), TOP, **more)


def words(id_, x, z, yaw, y, text, height, **more):
    return put(id_, "words", x, z, yaw, y, text=text, height=height, **more)


def sign(id_, x, z, yaw, y, text, **more):
    return P("front_sign_" + id_, "hospital_sign", x, z, yaw, y, text=text, **more)


N, S, W, E = 1.4, 8.9, -7.9, 7.9  # The faces of the lobby's walls.
SHOP = (-6.75, 4.0)
GLOBES = [(4.65, 6.9), (-3.7, 2.9), (4.9, 3.0), (-3.7, 6.6), (6, -7)]


def in_shop(x, z):
    """A place in the flower counter's own coordinates."""
    return SHOP[0] + z, SHOP[1] - x


PROPS = [
    put("medallion", "medallion", 0, 4.7), put("lines", "lines", 0, 4.7), put("laylight", "laylight", 0, 4.7, 0, CEILING),
    # Admissions
    put("desk", "desk", *DESK, 180), put("letters", "letters", DESK[0], S, 180, 2.62, text="HALE MEMORIAL\nHOSPITAL", height=0.3, second=0.17, drop=0.26),
    at_desk("lamp_west", "lamp", 17), at_desk("lamp_east", "lamp", 163), at_desk("ledger", "ledger", 42, 0.31), at_desk("bell", "bell", 63, 0.22), at_desk("form", "form", 85, 0.3), at_desk("easel", "easel", 111, 0.34), at_desk("typewriter", "typewriter", 138, 0.33),
    put("pigeonholes", "pigeonholes", DESK[0], S, 180, 1.1), put("chair", "chair", 4.4, 7.25, 160), put("lost", "lost", 6.35, S, 180, 1.0),
    words("label_admissions", *on_desk(90, 0.11)[:2], 180, 0.915, "ADMISSIONS", 0.045, material="#ece9de r0.3", depth=0.004),
    # Round the walls
    put("directory", "directory", -3.45, S, 180, 0.85), put("plant_directory", "plant_low", -4.85, 8.55, 30), put("plant_hatch", "plant", -2.05, 8.55, 200),
    put("booth", "booth", 7.42, 1.86, 270), put("telephone", "telephone", 7.82, 1.86 - 0.18, 270, 1.05), words("booth_word", 6.965, 1.86, 270, 2.27, "TELEPHONE", 0.075, material="#ece9de r0.3", depth=0.004),
    put("fountain", "fountain", 4.55, N), put("umbrellas", "umbrellas", 3.55, 1.68), put("wheelchair", "wheelchair", 2.35, 2.05), put("wheelchair_card", "rolling_place", 2.35, N, 0, 1.5, text="PLEASE TAKE ONE\nAND BRING IT BACK", height=0.032),
    put("plant_east", "plant", 6.35, 1.8, 80),
    # Waiting
    put("bench_1", "bench", -4.85, 1.72), put("bench_2", "bench", -2.65, 1.72), put("rug", "rug", -3.75, 3.15), put("low_table", "low_table", -3.75, 2.95),
    put("armchair_1", "armchair", -4.45, 4.15, 172), put("armchair_2", "armchair", -3.05, 4.15, 188),
    P("front_magazine_vantage", "magazine_vantage", -4.02, 2.85, 25, 0.46), P("front_magazine_idle", "magazine_idle_hour", -3.72, 3.2, -30, 0.46), P("front_magazine_supper", "magazine_slow_supper", -3.42, 2.98, 160, 0.46),
    put("vase", "vase", -3.8, 2.68, 0, 0.46), put("vase_desk", "vase", *on_desk(152, 0.45)[:2], 200, TOP),
    # Flowers and gifts
    put("flowers", "flowers", *SHOP, 90), put("cards", "cards", *in_shop(-0.72, 0.38), 90, 0.94), put("post", "post", *in_shop(0.72, 0.38), 90, 0.94),
    words("flowers_word", SHOP[0] + 0.83, SHOP[1], 90, 2.6, "FLOWERS", 0.17, material=COBALT, depth=0.02),
    # Signs over the ways out
    sign("ward", W, 6.2, 90, 2.62, "WARD"), sign("night", W, 2.15, 90, 2.38, "NIGHT STAFF", height=0.07), sign("consulting", E, 3.8, 270, 2.66, "CONSULTING\nLABORATORY", height=0.07),
    sign("xray", E, 7.6, 270, 2.38, "X-RAY"), sign("pharmacy", -5.8, S, 180, 2.38, "PHARMACY", height=0.07), sign("dispensary", 0, S, 180, 2.66, "DISPENSARY"), sign("elevator", 0, N, 0, 2.72, "ELEVATOR", height=0.07),
    P("front_clock", "hospital_clock", 2.35, S, 180, 2.5), P("front_speaker", "hospital_speaker", 7.0, S, 180, 2.9),
    # The passage
    put("chute", "chute", 4.5, -5.1, 180), put("linen", "linen", 7.6, -5.58, 270), put("gurney", "gurney", 6.0, -5.45, 90), put("hooks", "hooks", 4.1, -8.25, 90), put("polisher", "polisher", 7.5, -8.45, 235),
    sign("surgery", 4.1, -7, 90, 2.38, "SURGERY", height=0.07), sign("lab", E, -7, 270, 2.38, "LABORATORY", height=0.07), sign("children", 6, -8.9, 0, 2.66, "CHILDREN"), sign("way_out", 6.1, -5.1, 180, 2.0, "LOBBY, BY THE\nLABORATORY", hand="left", height=0.05),
    P("front_clock_passage", "hospital_clock", 4.5, -5.1, 180, 2.5), P("front_speaker_passage", "hospital_speaker", 4.1, -5.7, 90, 2.9),
    *[put(f"globe_{i + 1}", "lights", x, z, 0, CEILING) for i, (x, z) in enumerate(GLOBES)],
]
LIGHTS = [Lt(f"front_globe_{i + 1}", x, z, 2.6, (0.35, 0.35), [2.2, 1.9, 1.9, 1.8, 2.0][i], 8, WARM, panel=False) for i, (x, z) in enumerate(GLOBES)]
LIGHTS += [Lt("front_flowers", -6.3, 4.0, 2.2, (1.4, 0.1), 1.3, 5, WARM, panel=False)]
VIEWS = [
    view("front_enter", 0, 1.9, 180, -8), view("front_enter_east", 0.3, 2.2, 232, -8), view("front_enter_west", -0.3, 2.2, 125, -8), view("front_from_ward", -7.4, 6.2, -90, -8), view("front_from_xray", 7.3, 7.0, 62, -8),
    view("front_desk", 4.2, 4.9, 187, -16), view("front_desk_top", 5.6, 5.4, 160, -35, 1.75), view("front_desk_west", 2.9, 5.6, 215, -30), view("front_behind", 5.9, 8.5, 60, -25), view("front_flowers", -4.6, 4.0, 90, -8), view("front_flower_buckets", -7.35, 3.4, 150, -40),
    view("front_waiting", -1.6, 4.6, 60, -14), view("front_directory", -3.45, 6.7, 180, 0), view("front_corner", 4.2, 3.9, -40, -12), view("front_wheelchair", 3.5, 3.5, 35, -30, 1.4), view("front_fountain", 4.2, 2.6, -8, -30), view("front_booth", 5.9, 2.0, -90, -8),
    view("front_floor", 0, 1.5, 180, -45, 2.6), view("front_ceiling", 0, 2.2, 180, 50), view("front_passage", 7.2, -7.6, 125, -14), view("front_passage_back", 5.0, -5.9, -45, -14), view("front_passage_hooks", 6.4, -7.4, 70, -8),
    view("front_use_form", 0, 2, 180, station="Generated/Props/FrontForm/Station", use=True), view("front_use_phone", 0, 2, 180, station="Generated/Props/FrontTelephone/Station", use=True), view("front_use_chair", 0, 2, 180, station="Generated/Props/FrontWheelchair/Station", use=True),
    view("front_use_typewriter", 0, 2, 180, station="Generated/Props/FrontTypewriter/Station", use=True, call=["show_letter"]), view("front_use_cards", 0, 2, 180, station="Generated/Props/FrontCards/Station", use=True), view("front_use_gurney", 0, 2, 180, station="Generated/Props/FrontGurney/Station", use=True),
]
