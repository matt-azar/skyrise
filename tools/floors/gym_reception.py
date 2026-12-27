#!/usr/bin/env python3
"""The club's lobby on level 18: front desk, record board, trophy case, juice bar and lounge.

Fronts face +Z. The desk is half an ellipse, open toward the screen wall behind it, with
its flap at the east end. What stands on it is placed with `on_desk`. The desk's numbers
must agree with reception_desk.gd, and the juice bar's with reception_juice.gd.
"""
from gym_kit import *
from made_things import made, stored

GLOSS, PAPER = "#f5f2ea r0.25", "#efe9dc r0.9"
CHROME, STEEL = "#d3d7db r0.2 m0.55", "#c3c8cc r0.35 m0.3" # Bright even before the light is baked
SMOKE = "#2a3240 r0.35"
STRIPES = [COBALT, SKY, GREEN, YELLOW, ORANGE]
kinds = {}


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    return sorted(boxes, key=lambda q: (q.get("shape", "box") not in ("box", "cylinder"), "turn" in q))


def add(kind, boxes, script=None, **more):
    kinds["gym_reception_" + kind] = prop(clean(boxes), script=script and "gym/reception_" + script, **more)


def flat(points, low, high, mat):
    """An outline seen from above, as [x, z], between two heights."""
    near, far = min(p[1] for p in points), max(p[1] for p in points)
    deep = far - near
    return prism([[p[0], p[1] - near] for p in points], high - low, 0, (low + high) / 2 - deep / 2, (near + far) / 2, mat, turn=[90, 0, 0])


def ring(r, tube_, y, mat, n=32):
    return tube([[r * math.cos(math.tau * i / n), y, r * math.sin(math.tau * i / n)] for i in range(n + 1)], tube_, mat)


def slab(w, h, r, depth, x, y, z, mat):
    """An upright panel with round corners."""
    out = []
    for cx, cy, start in ((w / 2 - r, h - r, 0), (-w / 2 + r, h - r, 90), (-w / 2 + r, r, 180), (w / 2 - r, r, 270)):
        out += arc(cx, cy, r, start, start + 90, 6)
    return prism(out, depth, x, y, z, mat)


# The front desk

WIDE, DEEP, TOP = 2.6, 2.9, 1.04 # Half its width, its depth, and the height of its top
FLAP = 1.0 # The flap covers the last meter on the local -x side
DESK = (0, 9.6) # Where the middle of its open side stands; it faces north


def bow(inset, start, end, n=36):
    a, c = WIDE - inset, DEEP - inset
    return [[a * math.cos(math.radians(start + (end - start) * i / n)), c * math.sin(math.radians(start + (end - start) * i / n))] for i in range(n + 1)]


def band(outer, inner, low, high, mat, start=0.0, end=None):
    until = lambda inset: end or 180 - math.degrees(math.asin(FLAP / (DEEP - inset))) # Cut straight where the flap begins
    return flat(bow(outer, start, until(outer)) + bow(inner, start, until(inner))[::-1], low, high, mat)


def front_desk():
    q = [band(0.05, 0.62, TOP - 0.05, TOP, GLOSS), band(0.044, 0.07, TOP - 0.043, TOP - 0.007, CHROME), band(0.1, 0.13, 0.12, TOP - 0.05, GLOSS)]
    q += [band(0.14, 0.17, 0.0, 0.12, INK), band(0.13, 0.56, 0.44, 0.465, GLOSS), band(0.14, 0.5, 0.0, 0.03, INK)]
    q += [band(0.088, 0.1, 0.3 + i * 0.105, 0.3 + i * 0.105 + 0.085, STRIPES[i]) for i in range(5)]
    q += [band(0.04, 0.075, 0.19, 0.225, CHROME)]
    # Solid all the way round, but for the flap
    for i in range(13):
        a = 4 + i * 11.6
        x, z = (WIDE - 0.3) * math.cos(math.radians(a)), (DEEP - 0.3) * math.sin(math.radians(a))
        q.append({**hit(0.46, TOP, 0.62, x, 0, z), "turn": [0, rn(math.degrees(math.atan2(math.cos(math.radians(a)) / WIDE, math.sin(math.radians(a)) / DEEP)) + 90), 0]})
    # Upright ends, a drawer unit and what lives on the shelf
    q += [b(0.5, 0.94, 0.03, -2.14, 0.05, FLAP + 0.03, GLOSS), b(0.5, 0.94, 0.03, 2.24, 0.05, 0.03, GLOSS)]
    q += [b(0.6, 0.02, 0.26, 0.62, 0.7, 2.39, GLOSS), b(0.02, 0.27, 0.26, 0.33, 0.71, 2.39, GLOSS), b(0.02, 0.27, 0.26, 0.91, 0.71, 2.39, GLOSS)]
    for i, (x, z, turn) in enumerate(((-1.0, 2.2, 0), (-0.62, 2.36, 0), (1.45, 1.95, 0), (1.75, 1.62, 0))):
        q += [b(0.26, 0.2, 0.26, x, 0.465, z - 0.05, STRIPES[(i * 2) % 5]), b(0.27, 0.03, 0.27, x, 0.665, z - 0.05, INK)]
    add("desk", q, script="desk")


def on_desk(angle, inset=0.32, inward=False):
    """World x, z and yaw of a place on the desk. 0 degrees is its west end, 90 its front."""
    t = math.radians(angle)
    x, z = (WIDE - inset) * math.cos(t), (DEEP - inset) * math.sin(t)
    nx, nz = math.cos(t) / (WIDE - inset), math.sin(t) / (DEEP - inset)
    way = math.degrees(math.atan2(-nx, -nz)) + (180 if inward else 0)
    return DESK[0] - x, DESK[1] - z, round(way, 1)


def desk_things():
    add("bell", [cyl(0.105, 0.012, 0, 0, 0, INK), cyl(0.016, 0.02, 0, 0.012, 0, CHROME)], script="bell")
    add("book", [b(0.56, 0.02, 0.4, 0, 0, 0, INK, r=0.008), b(0.26, 0.016, 0.37, -0.132, 0.018, 0, PAPER, r=0.007), b(0.26, 0.016, 0.37, 0.132, 0.018, 0, PAPER, r=0.007), b(0.012, 0.004, 0.42, 0.0, 0.035, 0.01, ORANGE)], script="book")
    add("phone", [prism([[-0.11, 0], [0.11, 0], [0.11, 0.03], [-0.07, 0.085], [-0.11, 0.085]], 0.24, 0, 0, 0, ORANGE, turn=[0, -90, 0]), hit(0.24, 0.07, 0.2, 0, 0, 0)], script="phone")
    add("microphone", [prism([[-0.09, 0], [0.09, 0], [0.09, 0.04], [-0.06, 0.09], [-0.09, 0.09]], 0.36, 0, 0, 0, GLOSS, turn=[0, -90, 0]), b(0.37, 0.012, 0.19, 0, 0, 0, INK)], script="microphone")
    add("pager", [b(0.42, 0.2, 0.06, 0, 0, 0, GLOSS, r=0.02), b(0.44, 0.012, 0.1, 0, 0, 0, INK)], script="pager")
    add("pager_wall", [b(0.42, 0.2, 0.04, 0, 0, 0.02, GLOSS, r=0.018)], script="pager")
    add("card_index", [b(0.24, 0.015, 0.34, 0, 0, 0, INK), b(0.012, 0.09, 0.34, -0.114, 0.012, 0, COBALT), b(0.012, 0.09, 0.34, 0.114, 0.012, 0, COBALT), b(0.24, 0.11, 0.012, 0, 0.012, -0.164, COBALT), b(0.24, 0.07, 0.012, 0, 0.012, 0.164, COBALT)], script="card_index")
    add("stamp", [b(0.11, 0.014, 0.08, 0.1, 0, 0, "#23262c r0.5", r=0.005), b(0.095, 0.004, 0.066, 0.1, 0.012, 0, "#5c2016 r0.95"), b(0.13, 0.03, 0.09, -0.07, 0, 0, PAPER), b(0.132, 0.004, 0.092, -0.07, 0.027, 0, "#f7f3e8 r0.9")], script="stamp")
    add("desk_sign", [slab(0.44, 0.13, 0.03, 0.014, 0, 0.02, 0, INK), b(0.3, 0.02, 0.07, 0, 0, 0, CHROME, r=0.008)], script="sign")


def behind_desk():
    # A long white cupboard. The lost property door is made by its script.
    q = [hit(3.5, 0.8, 0.2, 0, 0, -0.1), hit(2.09, 0.8, 0.36, -0.7, 0, -0.02), hit(0.7, 0.8, 0.36, 1.38, 0, -0.02), b(3.5, 0.03, 0.44, 0, 0.77, 0, GLOSS, r=0.01), b(3.46, 0.06, 0.38, 0, 0, -0.01, INK)]
    q += [b(3.46, 0.02, 0.4, 0, 0.06, 0, GLOSS), b(3.46, 0.7, 0.012, 0, 0.07, -0.2, GLOSS)] + [b(0.02, 0.7, 0.4, -1.72 + i * 0.688, 0.07, 0, GLOSS) for i in range(6)]
    q += [b(0.67, 0.68, 0.018, -1.376 + i * 0.688, 0.08, 0.2, STRIPES[i], r=0.006) for i in range(5) if i != 3]
    q += [b(0.02, 0.16, 0.02, -1.376 + i * 0.688 + 0.27, 0.5, 0.218, CHROME, r=0.008) for i in range(5) if i != 3]
    add("cupboard", q, script="lost_property", merge=True)
    q = [b(0.62, 0.66, 0.02, 0, 0, 0.01, OAK, r=0.008), b(0.64, 0.035, 0.03, 0, 0.625, 0.015, COBALT), b(0.64, 0.035, 0.03, 0, 0, 0.015, COBALT)]
    add("keys", q, script="keys")
    q = [b(0.42, 0.2, 0.26, 0, 0, 0, GLOSS, r=0.02), b(0.385, 0.165, 0.01, 0, 0.0175, 0.128, SMOKE), b(0.18, 0.14, 0.006, -0.09, 0.03, 0.134, "#3b4454 r0.95")]
    q += [b(0.18, 0.004, 0.004, -0.09, 0.04 + i * 0.02, 0.138, CHROME) for i in range(7)]
    add("music", q, script="music")
    q = [cyl(0.42, 0.03, 0, 0, 0, CHROME), cyl(0.05, 0.4, 0, 0.03, 0, CHROME), lathe([[0, 0], [0.16, 0], [0.24, 0.03], [0.255, 0.07], [0.24, 0.1], [0, 0.095]], 0, 0.42, 0, VINYL_ORANGE)]
    back = [[0.235 * math.sin(math.radians(a)), 0.0, -0.235 * math.cos(math.radians(a))] for a in range(-75, 76, 15)]
    q += [tube([[p[0], 0.1, p[2]] for p in back], 0.05, VINYL_ORANGE, 0, 0.62, 0), tube([[-0.2, 0, -0.07], [-0.235, 0.12, -0.06]], 0.012, CHROME, 0, 0.5, 0), tube([[0.2, 0, -0.07], [0.235, 0.12, -0.06]], 0.012, CHROME, 0, 0.5, 0), hit(0.4, 0.5, 0.4, 0, 0, 0)]
    add("chair", q, seats=[{"at": [0, 0.52, 0], "size": [0.52, 0.86, 0.52]}])


def wall_things():
    add("speaker", [cyl(0.3, 0.05, 0, 0, 0, GLOSS), cyl(0.24, 0.006, 0, -0.005, 0, SMOKE)] + [ring(r, 0.004, -0.004, CHROME) for r in (0.05, 0.085, 0.12)], script="speaker")
    clock = [lathe([[0, 0], [0.2, 0], [0.215, 0.01], [0.215, 0.04], [0.2, 0.05], [0.19, 0.035], [0, 0.035]], 0, 0, 0.025, GLOSS, turn=[90, 0, 0], sides=40)]
    clock[0]["at"][1] = -0.025
    add("clock", clock, script="clock")
    q = [b(4.0, 2.42, 0.08, 0, 0, 0.04, INK, r=0.03), b(3.8, 1.72, 0.012, 0, 0.13, 0.08, BLACK)]
    q += [b(4.02, 0.02, 0.09, 0, y, 0.045, CHROME) for y in (-0.005, 2.405)] + [b(0.02, 2.42, 0.09, x, 0, 0.045, CHROME) for x in (-2.005, 2.005)]
    q += [b(0.72, 0.03, 0.006, -1.55 + i * 0.775, 2.0, 0.084, STRIPES[i]) for i in range(5)]
    add("board", q, script="board")


def kiosk():
    """The machine that makes membership cards."""
    q = [hit(0.72, 1.95, 0.5, 0, 0, -0.02), b(0.62, 0.08, 0.42, 0, 0, 0, INK), b(0.72, 0.84, 0.52, 0, 0.08, 0, COBALT, r=0.05), b(0.72, 0.09, 0.66, 0, 0.9, 0.06, GLOSS, r=0.035)]
    q += [b(0.72, 1.0, 0.34, 0, 0.97, -0.09, GLOSS, r=0.05), b(0.6, 0.42, 0.012, 0, 1.38, 0.08, SMOKE, r=0.005), b(0.62, 0.09, 0.012, 0, 1.845, 0.08, ORANGE, r=0.005)]
    q += [b(0.722, 0.05, 0.522, 0, 0.55 + i * 0.07, 0, [YELLOW, ORANGE][i], r=0.05) for i in range(2)]
    q += [b(0.2, 0.05, 0.03, 0.18, 1.12, 0.09, CHROME, r=0.008), b(0.13, 0.008, 0.02, 0.18, 1.14, 0.098, BLACK), b(0.22, 0.02, 0.1, 0.18, 1.075, 0.11, CHROME, r=0.006)]
    add("card_machine", q, script="card_machine")


def turnstile():
    q = []
    for x, wide in ((-0.62, 0.22), (0.56, 0.1)):
        q += [s(wide, 0.98, 0.72, x, 0.02, 0, GLOSS, r=0.04), b(wide + 0.01, 0.03, 0.73, x, 1.0, 0, CHROME, r=0.012), b(wide + 0.02, 0.05, 0.74, x, 0, 0, INK)]
        q += [b(wide + 0.004, 0.04, 0.724, x, 0.6 + i * 0.055, 0, [COBALT, YELLOW, ORANGE][i], r=0.02) for i in range(3)]
    # A chrome rail, and then the way past
    q += [tube([[0, 0, 0], [0, 0.9, 0], [0.04, 0.94, 0], [0.66, 0.94, 0], [0.7, 0.9, 0], [0.7, 0, 0]], 0.02, CHROME, -1.46, 0, 0), hit(0.72, 0.96, 0.05, -1.1, 0, 0)]
    q += [cyl(0.12, 0.012, x, 0, 0, CHROME) for x in (-1.46, -0.76)]
    add("turnstile", q, script="turnstile")


def directory():
    q = [s(0.98, 2.1, 0.09, 0, 0.0, 0, GLOSS, r=0.04), b(1.06, 0.05, 0.4, 0, 0, 0, INK, r=0.015), b(0.9, 0.38, 0.012, 0, 1.66, 0.044, INK, r=0.005)]
    q += [b(0.9, 0.11, 0.008, 0, 0.42 + i * 0.13, 0.044, c, r=0.003) for i, c in enumerate((SKY, YELLOW, ORANGE, COBALT, INK, INK, GREEN, COBALT, WHITE))]
    q += [b(0.982, 0.04, 0.094, 0, 0.12 + i * 0.045, 0, STRIPES[i]) for i in range(5)]
    add("directory", q, script="sign", merge=True)


def trophies():
    W = 2.3
    q = [hit(W, 0.5, 0.44, 0, 0, 0), hit(W, 2.1, 0.06, 0, 0, -0.2), hit(0.05, 2.1, 0.44, -W / 2, 0, 0), hit(0.05, 2.1, 0.44, W / 2, 0, 0)]
    q += [b(W, 0.44, 0.44, 0, 0.06, 0, GLOSS), b(W - 0.06, 0.06, 0.38, 0, 0, 0, INK), b(W, 0.06, 0.44, 0, 2.08, 0, GLOSS), b(W - 0.05, 1.56, 0.02, 0, 0.51, -0.205, INK)]
    q += [b(0.03, 1.58, 0.44, x, 0.5, 0, GLOSS) for x in (-W / 2 + 0.015, W / 2 - 0.015)] + [b(W - 0.06, 0.012, 0.34, 0, y, -0.03, "glass") for y in (1.02, 1.56)]
    q += [b(W + 0.002, 0.05, 0.442, 0, 0.14 + i * 0.06, 0, STRIPES[i]) for i in range(5)]
    q += [b(W - 0.1, 0.02, 0.05, 0, 2.06, 0.16, "#fff4da r0.4 g1.6")]
    add("trophies", q, script="trophies")


def notices():
    q = [b(1.24, 1.0, 0.03, 0, 0, 0.015, "#c39a63 r0.95")] + [b(1.28, 0.03, 0.05, 0, y, 0.025, GLOSS) for y in (-0.02, 0.99)] + [b(0.03, 1.04, 0.05, x, -0.02, 0.025, GLOSS) for x in (-0.625, 0.625)]
    add("notices", q, script="notices")


# Coats, shoes, towels, water

def comforts():
    q = [b(1.5, 0.16, 0.03, 0, 1.6, 0.015, GLOSS, r=0.012), b(1.5, 0.025, 0.032, 0, 1.64, 0.018, ORANGE), b(1.5, 0.025, 0.032, 0, 1.68, 0.018, YELLOW)]
    for i in range(7):
        x = -0.63 + i * 0.21
        q += [tube([[0, 0.02, 0.02], [0, 0.0, 0.07], [0, 0.03, 0.1]], 0.008, CHROME, x, 1.61, 0), tube([[0, 0.0, 0.02], [0, 0.05, 0.05], [0, 0.09, 0.08]], 0.008, CHROME, x, 1.69, 0), sph(0.026, 0.026, 0.026, x, 1.63, 0.1, CHROME, 10), sph(0.026, 0.026, 0.026, x, 1.77, 0.08, CHROME, 10)]
    q += [s(1.5, 0.04, 0.36, 0, 0.4, 0.2, VINYL_BLUE, r=0.018), b(0.04, 0.4, 0.3, -0.6, 0, 0.2, CHROME), b(0.04, 0.4, 0.3, 0.6, 0, 0.2, CHROME)]
    add("coats", q, script="coats", seats=[{"at": [x, 0.44, 0.2], "size": [0.7, 0.5, 0.4]} for x in (-0.36, 0.36)])
    q = [lathe([[0, 0], [0.14, 0], [0.15, 0.02], [0.15, 0.5], [0.16, 0.51], [0.15, 0.52], [0.138, 0.5], [0.138, 0.03], [0, 0.03]], 0, 0, 0, GLOSS), hit(0.26, 0.5, 0.26, 0, 0, 0)]
    q += [lathe([[0.1515, 0], [0.1515, 0.035]], 0, 0.14 + i * 0.05, 0, c) for i, c in enumerate((COBALT, SKY, YELLOW))]
    add("umbrellas", q, script="umbrellas")
    q = [s(0.62, 0.1, 0.42, 0, 0, 0, INK, r=0.03), s(0.62, 0.34, 0.2, 0, 0.08, -0.11, GLOSS, r=0.05), b(0.622, 0.04, 0.202, 0, 0.25, -0.11, ORANGE, r=0.02), b(0.622, 0.04, 0.202, 0, 0.3, -0.11, YELLOW, r=0.02)]
    q += [tube([[-0.27, 0, 0], [-0.27, 0.62, 0], [-0.22, 0.67, 0], [0.22, 0.67, 0], [0.27, 0.62, 0], [0.27, 0, 0]], 0.014, CHROME, 0, 0.4, -0.12)]
    add("shoe_brush", q, script="shoe_brush")
    q = [s(1.7, 0.86, 0.46, 0, 0, 0, GLOSS, r=0.03), b(1.74, 0.04, 0.52, 0, 0.86, 0.01, GLOSS, r=0.015), b(1.66, 0.05, 0.42, 0, 0, 0.01, INK)]
    q += [b(1.702, 0.05, 0.464, 0, 0.5 + i * 0.07, 0, c, r=0.03) for i, c in enumerate((GREEN, SKY))]
    q += [b(0.42, 0.5, 0.012, 0.56, 1.25, -0.216, CHROME, r=0.005), b(0.86, 0.02, 0.36, -0.36, 1.32, -0.05, GLOSS, r=0.008), b(0.86, 0.02, 0.36, -0.36, 1.68, -0.05, GLOSS, r=0.008), b(0.02, 0.42, 0.34, -0.8, 1.29, -0.05, GLOSS), b(0.02, 0.42, 0.34, 0.08, 1.29, -0.05, GLOSS), hit(0.9, 0.42, 0.24, -0.36, 1.29, -0.12)]
    add("towels", q, script="towels", models=[{"scene": "res://art/models/gym_towels/gym_towels.gltf", "at": [0, 0, 0], "only": ["Reception"]}])
    q = [s(0.4, 0.72, 0.34, 0, 0.12, 0.17, STEEL, r=0.04), b(0.36, 0.12, 0.28, 0, 0, 0.15, INK), s(0.44, 0.12, 0.4, 0, 0.82, 0.2, CHROME, r=0.05), lathe([[0, 0], [0.12, 0.002], [0.16, 0.012], [0.166, 0.014]], 0, 0.927, 0.21, STEEL)]
    q += [b(0.402, 0.05, 0.342, 0, 0.45 + i * 0.07, 0.17, c, r=0.03) for i, c in enumerate((COBALT, SKY))] + [tube([[-0.15, 0.0, 0.1], [-0.15, 0.03, 0.1], [-0.13, 0.05, 0.115]], 0.012, CHROME, 0, 0.93, 0)]
    add("fountain", q, script="fountain")
    q = [s(0.62, 1.0, 0.46, 0, 0, 0, INK, r=0.05), s(0.62, 0.8, 0.26, 0, 0.98, -0.1, GLOSS, r=0.05), b(0.64, 0.05, 0.5, 0, 0, 0, CHROME, r=0.015), b(0.5, 0.012, 0.12, 0, 1.0, 0.13, CHROME, r=0.005)]
    q += [cyl(0.5, 0.02, 0, 1.64, 0.035, YELLOW, turn=[90, 0, 0]), cyl(0.46, 0.024, 0, 1.638, 0.036, WHITE, turn=[90, 0, 0])]
    q += [b(0.622, 0.05, 0.462, 0, 0.62 + i * 0.07, 0, c, r=0.03) for i, c in enumerate((ORANGE, YELLOW, WHITE))]
    add("grip", q, script="grip")


# The juice bar

def juice_bar():
    L = 4.0
    outline = [[-L / 2, -0.3], [L / 2, -0.3]] + [[L / 2 + 0.3 * math.cos(math.radians(a)) * 0.98 - 0.0, 0.3 * math.sin(math.radians(a))] for a in range(-80, 91, 17)] + [[-L / 2 + 0.3 * math.cos(math.radians(a)), 0.3 * math.sin(math.radians(a))] for a in range(90, 271, 18)]
    small = [[p[0] * 0.975, p[1] * 0.8] for p in outline]
    q = [flat(outline, 1.0, 1.05, GLOSS), flat([[p[0] * 1.002, p[1] * 1.012] for p in outline], 1.008, 1.042, CHROME), flat(small, 0.12, 1.0, ORANGE), flat([[p[0] * 0.97, p[1] * 0.9] for p in small], 0, 0.12, INK), hit(L + 0.4, 1.05, 0.5, 0, 0, 0)]
    q += [flat([[p[0] * 1.004, p[1] * 1.025] for p in small], y, y + 0.07, c) for y, c in ((0.36, YELLOW), (0.46, WHITE), (0.56, YELLOW))]
    q += [tube([[-L / 2 + 0.1, 0, 0], [L / 2 - 0.1, 0, 0]], 0.022, CHROME, 0, 0.2, 0.36)] + [tube([[0, 0, 0], [0, 0, -0.13]], 0.012, CHROME, x, 0.2, 0.36) for x in (-1.6, -0.55, 0.55, 1.6)]
    add("juice_bar", q, script="juice")
    q = [cyl(0.4, 0.02, 0, 0, 0, CHROME), cyl(0.06, 0.68, 0, 0.02, 0, CHROME), ring(0.17, 0.011, 0.26, CHROME, 20), lathe([[0, 0], [0.13, 0], [0.185, 0.02], [0.195, 0.05], [0.18, 0.08], [0, 0.074]], 0, 0.69, 0, VINYL_ORANGE), hit(0.3, 0.72, 0.3, 0, 0, 0)]
    q += [tube([[math.cos(a) * 0.17, 0.26, math.sin(a) * 0.17], [0, 0.26, 0]], 0.008, CHROME) for a in (0, 1.571, 3.142, 4.712)]
    add("juice_stool", q, seats=[{"at": [0, 0.765, 0], "yaw": 180, "size": [0.42, 0.8, 0.42]}])
    q = [s(4.0, 0.9, 0.42, 0, 0, 0, GLOSS), b(4.04, 0.04, 0.48, 0, 0.9, 0.0, STEEL), b(3.94, 0.07, 0.4, 0, 0, 0.02, INK)]
    q += [b(0.76, 0.74, 0.016, -1.6 + i * 0.8, 0.12, 0.212, [YELLOW, ORANGE][i % 2], r=0.006) for i in range(5)] + [b(0.2, 0.016, 0.02, -1.6 + i * 0.8, 0.78, 0.228, CHROME, r=0.007) for i in range(5)]
    q += [b(2.3, 0.025, 0.26, 0.75, y, -0.08, GLOSS, r=0.01) for y in (1.36, 1.68)] + [b(0.03, 0.05, 0.24, x, y - 0.05, -0.09, CHROME) for x in (-0.3, 0.75, 1.8) for y in (1.36, 1.68)]
    def tumbler(x, y, z): return lathe([[0, 0], [0.03, 0], [0.034, 0.12], [0.032, 0.12], [0.029, 0.006], [0, 0.006]], x, y, z, "glass", sides=14)
    q += [tumbler(-0.3 + i * 0.095, 1.385, z) for i in range(10) for z in (-0.13, -0.03)]
    tints = ["#e9862b r0.2", "#c22f3d r0.2", "#f0cf4a r0.2", "#5a3b82 r0.2", "#7db24a r0.2"]
    for i in range(9): # Cordials
        q += [lathe([[0, 0], [0.036, 0], [0.038, 0.004], [0.038, 0.15], [0.014, 0.2], [0.014, 0.24], [0, 0.24]], 0.86 + i * 0.11, 1.385, -0.08, tints[i % 5], sides=16), cyl(0.032, 0.02, 0.86 + i * 0.11, 1.625, -0.08, GLOSS), lathe([[0.0385, 0], [0.0385, 0.06]], 0.86 + i * 0.11, 1.43, -0.08, PAPER, sides=16)]
    for i in range(6): # Tins
        q += [cyl(0.15, 0.17, -0.2 + i * 0.36, 1.705, -0.08, STRIPES[i % 5]), cyl(0.156, 0.018, -0.2 + i * 0.36, 1.872, -0.08, CHROME)]
    q += [b(0.6, 0.012, 0.32, -1.5, 0.9395, 0.0, CHROME), b(0.5, 0.006, 0.24, -1.5, 0.949, 0.01, "#6f747a r0.4 m0.8")] # A sink
    q += stored("crate_pine", 0.5, 0.18, 0.32, 1.55, 0.94, 0.0) + [part for i in range(15) for part in made("Orange", 1.36 + (i % 5) * 0.093, 1.133 + (i // 10) * 0.05, -0.06 + ((i // 5) % 2) * 0.1, i * 77 % 360, 1.13, kit="gym_things")]
    add("juice_shelves", q, merge=True)
    q = [b(1.5, 0.84, 0.03, 0, 0, 0.015, INK, r=0.012), b(1.54, 0.02, 0.04, 0, -0.01, 0.02, CHROME), b(1.54, 0.02, 0.04, 0, 0.83, 0.02, CHROME)]
    add("prices", q, script="sign")
    add("juice_letters", [b(2.2, 0.34, 0.03, 0, 0, 0.015, ORANGE, r=0.014)], script="sign")
    kinds["gym_reception_tap"] = prop([cyl(0.05, 0.02, 0, 0.94, 0, CHROME)], script="tap")


# The lounge

def lounge():
    for name, vinyl, line in (("orange", VINYL_ORANGE, WHITE), ("blue", VINYL_BLUE, WHITE), ("yellow", "#f2b632 r0.4", WHITE)):
        shell = [[0.0, 0.08], [0.36, 0.08], [0.42, 0.14], [0.43, 0.3], [0.4, 0.38], [0.0, 0.4]]
        q = [cyl(0.6, 0.08, 0, 0, 0, CHROME), lathe(shell, 0, 0, 0, vinyl, sides=32), lathe([[0.4305, 0], [0.4325, 0.02], [0.4305, 0.04]], 0, 0.2, 0, line, sides=32)]
        for level, (r, thick) in enumerate(((0.36, 0.085), (0.375, 0.085), (0.385, 0.08))):
            q += [tube([[r * math.sin(math.radians(a)), 0.1, -r * math.cos(math.radians(a))] for a in range(-105, 106, 14)], thick, vinyl, 0, 0.32 + level * 0.115, 0, sides=10)]
            q += [sph(thick * 2, thick * 2, thick * 2, r * math.sin(math.radians(a)), 0.42 + level * 0.115 - thick, -r * math.cos(math.radians(a)), vinyl, 12) for a in (-105, 105)]
        q += [hit(0.76, 0.42, 0.66, 0, 0, 0.0), hit(0.76, 0.68, 0.16, 0, 0, -0.36)]
        add("lounge_" + name, q, seats=[{"at": [0, 0.42, 0.04], "size": [0.8, 0.8, 0.8]}])
    q = [lathe([[0, 0], [0.3, 0], [0.3, 0.012], [0.05, 0.03], [0.045, 0.33], [0.2, 0.36], [0, 0.36]], 0, 0, 0, GLOSS), lathe([[0, 0], [0.56, 0], [0.58, 0.01], [0.58, 0.03], [0.56, 0.04], [0, 0.04]], 0, 0.36, 0, GLOSS, sides=40), lathe([[0.581, 0], [0.581, 0.014]], 0, 0.373, 0, CHROME, sides=40), hit(0.8, 0.4, 0.8, 0, 0, 0)]
    add("low_table", q)
    q = [cyl(1.1, 0.08, 0, 0, 0, INK), lathe([[0, 0.08], [0.66, 0.08], [0.72, 0.14], [0.73, 0.3], [0.68, 0.4], [0.4, 0.42], [0, 0.42]], 0, 0, 0, VINYL_BLUE, sides=44), lathe([[0.731, 0], [0.733, 0.02], [0.731, 0.04]], 0, 0.2, 0, WHITE, sides=44)]
    q += [lathe([[0.27, 0], [0.31, 0.05], [0.31, 0.2], [0.26, 0.28], [0, 0.3]], 0, 0.41, 0, "#7fb9e0 r0.4", sides=36), hit(1.1, 0.42, 1.1, 0, 0, 0), hit(0.4, 0.7, 0.4, 0, 0, 0)]
    q += [ring(0.695, 0.008, 0.402, WHITE), ring(0.41, 0.01, 0.425, WHITE), ring(0.265, 0.008, 0.695, WHITE), sph(0.07, 0.045, 0.07, 0, 0.69, 0, WHITE)]
    for i in range(8):
        c, sn = math.cos(math.tau * (i + 0.5) / 8), math.sin(math.tau * (i + 0.5) / 8)
        q.append(tube([[0.42 * c, 0.424, 0.42 * sn], [0.675 * c, 0.404, 0.675 * sn], [0.722 * c, 0.34, 0.722 * sn], [0.737 * c, 0.24, 0.737 * sn]], 0.006, "#173f8a r0.5"))
        q.append(sph(0.045, 0.045, 0.045, 0.312 * c, 0.515, 0.312 * sn, WHITE, 10))
    add("pouf", q, seats=[{"at": [round(0.42 * math.sin(math.radians(a)), 3), 0.43, round(0.42 * math.cos(math.radians(a)), 3)], "yaw": a, "size": [0.7, 0.6, 0.5]} for a in (0, 90, 180, 270)])
    edges = [(0, 0.55, WHITE), (0.55, 0.85, ORANGE), (0.85, 1.12, YELLOW), (1.12, 1.4, WHITE), (1.4, 1.68, SKY), (1.68, 2.05, COBALT)]
    q = [lathe([[outer, 0], [outer, 0.01], [outer - 0.004, 0.012], [inner, 0.012]], 0, 0, 0, c.split()[0] + " r0.98", sides=56) for inner, outer, c in edges]
    add("rug", q, merge=True)
    q = [lathe([[0, 0], [0.24, 0], [0.31, 0.03], [0.33, 0.12], [0.33, 0.44], [0.31, 0.46], [0.29, 0.44], [0.29, 0.4], [0, 0.4]], 0, 0, 0, GLOSS, sides=32), cyl(0.57, 0.01, 0, 0.4, 0, "greenhouse_soil"), hit(0.5, 1.1, 0.5, 0, 0, 0)]
    q += [lathe([[0.3315, 0], [0.3315, 0.045]], 0, 0.16 + i * 0.06, 0, c, sides=32) for i, c in enumerate((GREEN, SKY, COBALT))]
    tree = "pachira_aquatica_01" # A file of four trees, two meters apart
    for name, part, x, scale in (("planter", "b", 0, 1.1), ("planter_low", "c", -1.9785, 1.3), ("planter_wide", "a", 2, 1.15)):
        add(name, q, models=[model(tree, x * scale, 0.38, 0, scale=scale, only=[f"{tree}_bark_{part}", f"{tree}_leaves_{part}"])])
    # Lamps: a flat drum on the ceiling, and a globe on a chrome rod
    add("drum", [cyl(0.72, 0.13, 0, -0.13, 0, "#fff6e4 r0.5 g1.5"), lathe([[0.36, 0], [0.374, 0], [0.374, 0.03], [0.36, 0.03]], 0, -0.03, 0, CHROME, sides=40), lathe([[0.36, 0], [0.37, 0], [0.37, 0.018], [0.36, 0.018]], 0, -0.135, 0, CHROME, sides=40)], merge=True)
    add("globe", [sph(0.34, 0.34, 0.34, 0, -1.15, 0, "#fff6e4 r0.4 g1.7", 24), cyl(0.014, 0.8, 0, -0.82, 0, CHROME), cyl(0.12, 0.03, 0, -0.03, 0, CHROME), cyl(0.09, 0.03, 0, -0.83, 0, CHROME)], merge=True)


for build in (front_desk, desk_things, behind_desk, wall_things, kiosk, turnstile, directory, trophies, notices, comforts, juice_bar, lounge):
    build()
wprops("gym_reception", kinds, apart=True)


def put(id_, kind, x, z, yaw=0, y=None, **more):
    return P("reception_" + id_, "gym_reception_" + kind, x, z, yaw, y, **more)


def desk(id_, kind, angle, inset=0.32, inward=False, **more):
    x, z, yaw = on_desk(angle, inset, inward)
    return put(id_, kind, x, z, yaw, TOP, **more)


CEILING = 3.75
SCREEN_N, SCREEN_S = 9.6, 9.8 # The faces of the wall behind the desk
LOUNGE = (0.6, 12.45)
WALLS = [wall("reception_screen", [-2.6, 9.7], [2.6, 9.7], "gym_wall", thickness=0.2)]
PROPS = [
    put("desk", "desk", *DESK, 180),
    desk("phone", "phone", 36, inward=True), desk("pager", "pager", 55, inward=True), desk("microphone", "microphone", 68, inward=True),
    desk("book", "book", 92), desk("desk_sign", "desk_sign", 79.5, 0.2, sign="desk"), desk("bell", "bell", 105), desk("stamp", "stamp", 117), desk("card_index", "card_index", 133, inward=True),
    put("cupboard", "cupboard", -0.2, SCREEN_N - 0.22, 180), put("music", "music", -1.62, SCREEN_N - 0.2, 180, 0.8),
    put("keys", "keys", -2.12, SCREEN_N, 180, 1.18), put("chair", "chair", 0.15, 8.05, 180),
    put("clock", "clock", 2.12, SCREEN_N, 180, 2.35), put("clock_lounge", "clock", 1.95, SCREEN_S, 0, 2.2),
    put("card_machine", "card_machine", 3.95, 7.1, 200), put("machine_sign", "desk_sign", 3.95, 7.1, 200, 1.97, sign="machine"),
    put("board", "board", 7.925, 6.6, 270, 0.72),
    put("pouf", "pouf", 4.7, 4.75, 45),
    put("turnstile", "turnstile", -3.45, 8.75),
    put("directory", "directory", -3.0, 5.0, 135, sign="directory"),
    put("trophies", "trophies", 0, SCREEN_S + 0.23), put("notices", "notices", -1.9, SCREEN_S, 0, 1.05), put("pager_wall", "pager_wall", 1.95, SCREEN_S, 0, 1.6),
    # The north wall
    put("coats", "coats", -4.6, 1.375), put("umbrellas", "umbrellas", -3.55, 1.6), put("shoe_brush", "shoe_brush", -2.9, 1.62), put("fountain", "fountain", 3.3, 1.375),
    put("plant_east", "planter_wide", 2.3, 1.85), put("plant_corner", "planter", 5.6, 1.85, 70),
    # The west wall and under the stairs
    put("towels", "towels", -7.68, 5.55, 90), put("grip", "grip", -7.55, 7.35, 90), put("plant_stairs", "planter_low", -7.3, 8.45, 40),
    # The juice bar
    put("juice", "juice_bar", 5.75, 12.2, 270), put("juice_shelves", "juice_shelves", 7.7, 12.3, 270), put("juice_tap", "tap", 7.75, 10.8, 270),
    put("juice_letters", "juice_letters", 7.925, 13.05, 270, 2.78, sign="juice"), put("prices", "prices", 7.925, 11.1, 270, 1.75, sign="prices"),
    *[put(f"stool_{i + 1}", "juice_stool", 5.05, 10.7 + i * 0.75, 270) for i in range(5)],
    P("reception_tab", "document", 5.72, 13.95, 270, 1.053, text="gym_reception/tab"),
    # The lounge
    put("rug", "rug", *LOUNGE), put("low_table", "low_table", *LOUNGE),
    *[put(f"seat_{i + 1}", "lounge_" + color, LOUNGE[0] + 1.38 * math.sin(math.radians(a)), LOUNGE[1] + 1.38 * math.cos(math.radians(a)), a + 180)
      for i, (a, color) in enumerate(((40, "orange"), (115, "blue"), (245, "yellow"), (320, "orange")))],
    P("reception_magazine_vantage", "magazine_vantage", LOUNGE[0] - 0.28, LOUNGE[1] + 0.2, 25, 0.405), P("reception_magazine_idle", "magazine_idle_hour", LOUNGE[0] + 0.3, LOUNGE[1] - 0.12, -35, 0.405),
    P("reception_newspaper", "document", LOUNGE[0] - 0.05, LOUNGE[1] - 0.22, 170, 0.405, text="gym_reception/newspaper"),
    put("plant_west", "planter", -2.7, 14.3, 20), put("plant_south", "planter_wide", 4.0, 14.35, 130),
    # Loudspeakers in the ceiling, so an announcement can be heard anywhere
    *[put(f"speaker_{i + 1}", "speaker", x, z, 0, CEILING - 0.05) for i, (x, z) in enumerate(((0, 5.6), (-4.4, 12.4), (-14, 9), (-3.8, -10), (9.2, 0)))],
    *up(1, *[put(f"speaker_{i + 6}", "speaker", x, z, 0, CEILING - 0.05) for i, (x, z) in enumerate(((0, 8), (-19, 0), (19, 0)))]),
    *up(2, put("speaker_9", "speaker", 0, 7, 0, CEILING - 0.05)),
]
DRUMS = [(-5.0, 3.2), (-1.7, 3.7), (1.7, 3.7), (5.0, 3.2), (-4.4, 6.6), (4.9, 6.2), (-4.4, 10.2), (4.2, 9.6), (-4.6, 13.4), (-0.9, 12.4), (2.4, 12.4), (6.9, 5.4)]
GLOBES = [(-1.75, 7.75), (1.75, 7.75), (5.75, 11.0), (5.75, 12.2), (5.75, 13.4)]
WARM = "#fff0d8"
PROPS += [put(f"drum_{i + 1}", "drum", x, z, 0, CEILING) for i, (x, z) in enumerate(DRUMS)]
PROPS += [put(f"globe_{i + 1}", "globe", x, z, 0, CEILING) for i, (x, z) in enumerate(GLOBES)]
LIGHTS = [Lt(f"reception_drum_{i + 1}", x, z, 3.5, (0.7, 0.7), 1.0, 7, WARM, panel=False) for i, (x, z) in enumerate(DRUMS)]
LIGHTS += [Lt("reception_desk", 0, 7.5, 2.4, (0.4, 0.4), 0.9, 5.5, WARM, panel=False), Lt("reception_juice", 5.9, 12.2, 2.4, (0.4, 0.4), 0.9, 5.5, WARM, panel=False), Lt("reception_bar_back", 6.9, 12.2, 3.4, (0.4, 0.4), 0.7, 4.5, WARM, panel=False), Lt("reception_towels", -7.0, 6.2, 3.3, (0.4, 0.4), 0.6, 4.5, WARM, panel=False)]


def look(name, x, z, yaw, pitch=-8, y=1.67):
    return {"name": "gym_reception_" + name, "level": 18, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [
    look("arrive", 0, 2.2, 180), look("desk", 0, 5.4, 180, -22), look("behind", 1.9, 9.1, 40, -28), look("clerk", 0, 8.7, 0, -30),
    look("board", 5.0, 6.6, -90, 2), look("machine", 3.3, 5.4, 200, -10), look("turnstile", -4.2, 6.4, 180, -12), look("west", -2.8, 7.6, 90, -5),
    look("lounge", -2.6, 14.4, -45, -14), look("trophies", 0, 12.0, 0, -6), look("juice", 3.6, 11.9, -90, -8), look("juice_back", 6.9, 14.3, 25, -20),
    look("north", 0.8, 6.0, 40, -5), look("north_east", 0.5, 5.6, -40, -5), look("stairs", -3.4, 14.2, 60, 0), look("book", 0.1, 6.65, 180, -62),
    look("phone", -1.0, 8.4, 115, -48), look("counter", 4.6, 12.6, -90, -22), look("grip", -6.3, 7.35, 90, 0), look("keys", -1.75, 8.5, 160, -14), look("notices", -1.9, 10.75, 0, -4),
    look("towels", -6.4, 5.5, 90, -8), look("fountain", 3.2, 2.9, 0, -25), look("coats", -4.0, 3.2, 10, -14), look("low_table", 0.6, 13.6, 0, -45), look("card_index", 0.9, 8.3, -40, -48), look("board_near", 6.4, 6.4, -90, 0),
]
