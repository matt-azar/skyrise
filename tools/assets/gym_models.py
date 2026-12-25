#!/usr/bin/env python3
"""Makes the athletic club's soft things: towels, boxing gloves, chairs, coats and ballet shoes.

  tools/assets/gym_models.py [NAME ...]
"""
import math
from mall_kit import *
from mall_toy_models import shell, legs

MODELS.clear() # Only those below.

WHITE, INK, COBALT, SKY, ORANGE, YELLOW, GREEN = "#f1ece0", "#1c2b4a", "#1f57b8", "#7fb9e0", "#e4572e", "#f2b632", "#3f8f5f"


def towel(size, color=WHITE, stripe=None, at=(0, 0, 0), turn=0, seed=0):
    """A towel folded twice, with its folds to the front and a stripe across, on its underside."""
    w, h, d = size
    f, b = d / 2, -d / 2
    side = [(b, 0.004), (f - 0.02, 0.0), (f - 0.004, h * 0.12), (f, h * 0.27), (f - 0.004, h * 0.43), (f - 0.014, h * 0.5), (f - 0.005, h * 0.57), (f - 0.001, h * 0.74),
            (f - 0.007, h * 0.92), (f - 0.026, h), (0, h * 1.02), (b + 0.004, h * 0.97), (b + 0.012, h * 0.52)]
    at_x = [-0.5, -0.46, 0.13, 0.13, 0.29, 0.29, 0.46, 0.5] if stripe else [-0.5, -0.46, 0.0, 0.46, 0.5]
    points, faces, count = [], [], len(side)
    for i, x in enumerate(at_x):
        edge = abs(x) == 0.5
        for z, y in side:
            wave = 0.0022 * math.sin(x * 9 + seed + y * 40)
            points.append((x * w, h * 0.5 + (y - h * 0.5) * (0.9 if edge else 1) + wave, z * (0.985 if edge else 1) + wave))
    for i in range(len(at_x) - 1):
        faces += [(i * count + j, i * count + (j + 1) % count, (i + 1) * count + (j + 1) % count, (i + 1) * count + j) for j in range(count)]
    faces += [tuple(range(count - 1, -1, -1)), tuple(range((len(at_x) - 1) * count, len(at_x) * count))]
    thing = mesh(points, faces, "towel", 70)
    kit._outward(thing)
    data = thing.data
    band = {k * count + j for k, x in enumerate(at_x) if x in (0.13, 0.29) and k in (3, 4) for j in range(count)} if stripe else set()
    dark = mix(color, "#6a6052", 0.45)
    marks = {i for i in range(len(points)) if i % count in (5, 12)}
    colors = [mix(stripe, "#000000", 0.25 if i in marks else 0) if i in band else (dark if i in marks else rgb(color)) for i in range(len(points))]
    tint(thing, WHITE, 0.97)
    made = data.attributes["tint"]
    # The points keep their order, so colors can be given by number.
    if len(data.vertices) == len(points):
        for i, c in enumerate(colors):
            made.data[i].vector = [kit._linear(v) for v in c]
    return [place(thing, at, (0, turn, 0))]


def roll(at, color=WHITE, stripe=YELLOW, turn=0, radius=0.064, long=0.3):
    """A rolled towel lying along z, its end showing the turns."""
    r, l = radius, long / 2
    outline = [[0, -l + 0.006], [r * 0.5, -l + 0.004], [r * 0.9, -l], [r, -l + 0.012], [r * 1.01, l * 0.45], [r * 1.02, l * 0.46], [r * 1.02, l * 0.68], [r * 1.01, l * 0.69], [r, l - 0.012], [r * 0.93, l]]
    outline += [[r * 0.8, l - 0.002], [r * 0.76, l - 0.009], [r * 0.7, l - 0.001], [r * 0.54, l - 0.002], [r * 0.5, l - 0.009], [r * 0.44, l - 0.001], [r * 0.28, l - 0.003], [r * 0.22, l - 0.01], [0, l - 0.004]]
    body = lathe(outline, sides=16, sharp=80)

    def shade(p, n):
        out = math.hypot(p.x, p.z)
        if p.y > l - 0.02 and out < r * 0.9 and p.y < l - 0.0065:
            return mix(color, "#4a4234", 0.6)
        return stripe if l * 0.455 < p.y < l * 0.685 else color
    bend(tint(body, shade, 0.97), lambda x, y, z: [x * (1 + 0.03 * math.sin(3 * math.atan2(z, x))), y, z])
    return [place(place(body, turn=(0, turn, 0)), at, (90, 0, 0))]


@model("Folded towels with stripes, one of each and a full shelf of them for four rooms, and rolled ones")
def gym_towels():
    dice = random.Random(4)
    parts = {
        "Green": towel([0.28, 0.066, 0.26], stripe=GREEN), "Cobalt": towel([0.3, 0.085, 0.31], stripe=COBALT),
        "Orange": towel([0.32, 0.05, 0.23], stripe=ORANGE), "Yellow": towel([0.3, 0.046, 0.2], stripe=YELLOW), "AllOrange": towel([0.32, 0.05, 0.23], ORANGE, WHITE),
        "Rolled": roll((0, 0, 0)), "Plain": towel([0.27, 0.1, 0.19], "#ffffff"), "Blanket": towel([0.44, 0.078, 0.32], "#ffffff"), "Baths": [], "Pool": [], "Reception": [], "Court": [], "Training": []}
    for shelf in range(4):
        for col in range(4):
            tall = dice.choice((2, 3, 3, 4)) if shelf < 3 else dice.choice((1, 2, 3))
            for i in range(tall):
                parts["Baths"] += towel([0.3, 0.068, 0.27], stripe=GREEN, at=((col - 1.5) * 0.335 + dice.uniform(-0.007, 0.007), 0.146 + shelf * 0.38 + i * 0.069, 0.01), turn=dice.uniform(-2, 2), seed=i + col)
    for shelf, y in enumerate((0.106, 0.546)):
        for i in range(3):
            for j in range(4 if shelf == 0 else 3):
                blue = dice.random() < 0.34
                parts["Pool"] += towel([0.3, 0.073, 0.31], "#2a62be" if blue else WHITE, WHITE if blue else COBALT, (-0.34 + i * 0.34 + dice.uniform(-0.008, 0.008), y + j * 0.0735, 0.01), dice.uniform(-2, 2), i + j)
    looks = [(SKY, WHITE), (WHITE, GREEN), (GREEN, WHITE), (WHITE, SKY)]
    for j in range(3):
        for base, count, first in ((1.341, 5 - j % 2, 0), (1.701, 3 + j % 2, 1)):
            for i in range(count):
                parts["Reception"] += towel([0.26, 0.053, 0.28], *looks[(i + j + first) % 4], (-0.66 + j * 0.28, base + i * 0.0535, -0.05), dice.uniform(-2, 2), i + j)
    for i in range(3):
        parts["Court"] += towel([0.34, 0.061, 0.26], stripe=ORANGE, at=(-0.2, 0.341 + i * 0.062, 0), turn=dice.uniform(-2, 2), seed=i)
    for i, stripe in enumerate((YELLOW, ORANGE, COBALT, GREEN, SKY)):
        parts["Training"] += towel([0.34, 0.052, 0.26], stripe=stripe, at=(-0.22, 0.461 + i * 0.0525, 0), turn=dice.uniform(-2, 2), seed=i)
    return parts


def blob(lumps, faces, grain=0.006, passes=5):
    """One smooth skin round some eggs: (size, at, turn)."""
    things = [kit_ball(size, at, turn) for size, at, turn in lumps]
    import bpy
    for thing in things:
        thing.select_set(True)
    whole = things[0]
    joiner = [whole] + things[1:]
    for other in joiner[1:]:
        union = whole.modifiers.new("add", "BOOLEAN")
        union.operation, union.solver, union.object = "UNION", "EXACT", other
        apply(whole)
        bpy.data.objects.remove(other)
    cells = whole.modifiers.new("cells", "REMESH")
    cells.mode, cells.voxel_size = "VOXEL", grain
    soft = whole.modifiers.new("soft", "SMOOTH")
    soft.factor, soft.iterations = 0.6, passes
    apply(whole)
    thin(whole, faces)
    whole["smooth"] = 80
    return whole


def kit_ball(size, at, turn):
    return ball(size, at, 24, 16, turn)


@model("Laced boxing gloves, left and right, pointing along -z: white leather to be colored, and the white trim")
def gym_boxing_gloves():
    parts = {}
    for name, side in (("Left", -1), ("Right", 1)):
        mitt = blob([((0.138, 0.118, 0.145), (0, 0.006, -0.032), (0, 0, 0)), ((0.126, 0.085, 0.11), (0, -0.026, -0.008), (0, 0, 0)), ((0.118, 0.106, 0.22), (0, 0.0, 0.05), (0, 0, 0)),
                     ((0.106, 0.104, 0.13), (0, 0, 0.1), (0, 0, 0)), ((0.052, 0.056, 0.115), (-side * 0.062, -0.004, -0.002), (-10, side * 10, 0)), ((0.05, 0.05, 0.07), (-side * 0.046, 0.0, 0.05), (0, side * 24, 0))], 620)
        tint(mitt, mottled("#ffffff", "#ececec", 0.03), 0.36)
        parts[name] = [mitt, tint(lathe([[0.049, 0], [0.053, 0.008], [0.0515, 0.085], [0.046, 0.1], [0.04, 0.09]], (0, 0, 0.1), 16, (90, 0, 0)), "#ffffff", 0.36)]
        trim = [tint(lathe([[0.0515, 0], [0.0545, 0.004], [0.054, 0.03], [0.051, 0.034]], (0, 0, 0.146), 16, (90, 0, 0)), WHITE, 0.75)]
        # The laces, on the palm.
        for i in range(4):
            z = 0.062 + i * 0.017
            for lean in (-1, 1):
                trim.append(tint(tube([(-0.013, -0.0475 - 0.002 * i, z - lean * 0.006), (0, -0.0515 - 0.001 * i, z), (0.013, -0.0475 - 0.002 * i, z + lean * 0.006)], 0.0017, 4, steps=1), WHITE, 0.8))
        trim.append(tint(box([0.045, 0.0025, 0.02], (0, 0.0535, 0.163), 0.001, 1), INK, 0.6))
        parts[name + "Trim"] = trim
    return parts


@model("A molded plastic chair on steel legs in the club's colors")
def gym_chair():
    parts = {name: [place(thing, (0, 0.455, 0)) for thing in shell(color)] for name, color in (("Orange", ORANGE), ("Blue", COBALT), ("Sky", SKY))}
    parts["Legs"] = legs(0.458)
    return parts


def hung_coat(color, long, shoulder, hem, sleeve, seed, lines):
    """A coat hanging by its collar loop from the origin, its front to +z."""
    dark = mix(color, "#000000", 0.32)
    rows, count = 13, 26

    def at(j, i):
        a = math.tau * i
        y = -long * j
        drop = step(0.0, 0.24, j)
        wide = 0.055 + (shoulder - 0.055) * drop ** 0.8 + (hem - shoulder) * step(0.2, 1, j)
        deep = 0.04 + 0.035 * drop + 0.03 * j
        fold = 1 + (0.13 * step(0.15, 0.9, j)) * math.sin(a * 5 + seed + j * 1.3) + 0.05 * step(0.1, 0.5, j) * math.sin(a * 9 + seed * 2)
        front = math.cos(a)
        z = front * deep * fold + 0.025 - (0.02 * drop if front < 0 else 0) # Flat against the wall behind.
        return (math.sin(a) * wide * (1 + 0.4 * (fold - 1)), y - 0.045 * abs(math.sin(a)) ** 2 * (1 - drop) + 0.012 * math.sin(a * 3 + seed) * j, max(z, -0.035))
    body = skin(rows, count, at)
    body["smooth"] = 70
    out = [tint(body, lambda p, n: mix(dark, color, 0.45 + 0.55 * step(-0.1, 0.8, abs(n.z))), lines["rough"])]
    for side in (-1, 1):
        path = [(side * (shoulder - 0.085), -0.12, 0.024), (side * (shoulder - 0.012), -0.178, 0.03), (side * (shoulder + 0.03), -0.32, 0.04), (side * (shoulder + 0.028), -sleeve * 0.75, 0.05), (side * (shoulder + 0.012), -sleeve, 0.062)]
        arm = tube(path, [0.022, 0.053, 0.052, 0.047, 0.05], 10, steps=3)
        rough_up(arm, 0.006, 0.07, seed + side)
        out.append(tint(arm, lambda p, n: mix(dark, color, 0.4 + 0.6 * step(-0.1, 0.8, abs(n.z))), lines["rough"]))
        if "cuff" in lines:
            out.append(tint(tube([(side * (shoulder + 0.0145), -sleeve + 0.045, 0.0595), (side * (shoulder + 0.0115), -sleeve - 0.008, 0.0625)], [0.0585, 0.055], 10, steps=1), lines["cuff"], 0.85))
    return out


@model("A yellow raincoat and a blue track top, hanging from hooks, and both folded")
def gym_coats():
    yellow, blue = "#e3b53a", COBALT
    rain = hung_coat(yellow, 0.95, 0.18, 0.235, 0.66, 1.0, {"rough": 0.42})
    dark = mix(yellow, "#4a3000", 0.35)
    # A hood fallen back, a placket with buttons, and pocket flaps.
    hood = skin(6, 14, lambda j, i: ((0.045 + 0.075 * math.sin(math.pi * min(1, j * 0.8 + 0.1))) * math.sin(math.tau * i), -0.02 - 0.15 * j, 0.035 + (0.035 + 0.05 * math.sin(math.pi * j)) * math.cos(math.tau * i)))
    rain.append(tint(hood, lambda p, n: mix(dark, yellow, 0.3 + 0.7 * step(-0.1, 0.8, abs(n.z))), 0.42))
    rain.append(tint(tube([(0.0, -0.17, 0.106), (0.003, -0.4, 0.112), (0.0, -0.7, 0.124), (0, -0.92, 0.133)], [0.014, 0.014, 0.015, 0.015], 5, steps=2), mix(yellow, "#000000", 0.08), 0.42))
    for i in range(5):
        rain.append(tint(ball([0.02, 0.02, 0.008], (0.002, -0.24 - i * 0.145, 0.124 + i * 0.0045), 8, 4), INK, 0.35))
    for side in (-1, 1):
        rain.append(tint(box([0.1, 0.045, 0.012], (side * 0.115, -0.64, 0.094), 0.004, 1, (-4, side * 26, 0)), mix(yellow, "#000000", 0.12), 0.42))
    top = hung_coat(blue, 0.62, 0.178, 0.185, 0.6, 2.4, {"rough": 0.8, "cuff": WHITE})
    top.append(tint(tube([(0, -0.03, 0.075), (0.001, -0.3, 0.1055), (0, -0.6, 0.117)], 0.0045, 5, steps=2), "#c4c8ca", 0.3, 0.8))
    collar = lathe([[0.05, 0], [0.058, 0.004], [0.05, 0.05], [0.043, 0.048], [0.046, 0.004]], (0, -0.045, 0.03), 14)
    top.append(tint(collar, WHITE, 0.85))
    for y, color in ((-0.245, WHITE), (-0.275, ORANGE)):
        ring = []
        for i in range(27):
            a = math.tau * i / 26
            j = -y / 0.62
            fold = 1 + (0.13 * step(0.15, 0.9, j)) * math.sin(a * 5 + 2.4 + j * 1.3) + 0.05 * step(0.1, 0.5, j) * math.sin(a * 9 + 4.8)
            drop = step(0.0, 0.24, j)
            wide = 0.055 + (0.178 - 0.055) * drop ** 0.8 + 0.007 * step(0.2, 1, j)
            deep = 0.04 + 0.035 * drop + 0.03 * j
            c = math.cos(a)
            if c > -0.15:
                ring.append((a if a < math.pi else a - math.tau, (math.sin(a) * wide * (1 + 0.4 * (fold - 1)) * 1.012, y, c * deep * fold + 0.028)))
        top.append(tint(tube([p for _, p in sorted(ring)][::1], 0.0095, 5, steps=1), color, 0.8))
    rain.append(tint(ball([0.09, 0.02, 0.075], (0, -0.025, 0.028), 10, 4), "#5a4410", 0.9))
    top.append(tint(ball([0.088, 0.02, 0.088], (0, -0.022, 0.03), 10, 4), "#12336a", 0.9))
    tabs = [tint(tube([(-0.012, -0.04, 0), (0, 0.004, 0.0), (0.012, -0.04, 0)], 0.0025, 4, steps=2), INK, 0.8)]
    rain += [copy(tabs[0])]
    top += tabs
    return {"Raincoat": rain, "TrackTop": top, "RaincoatFolded": towel([0.36, 0.1, 0.26], yellow, None), "TrackTopFolded": towel([0.34, 0.09, 0.26], blue, WHITE)}


@model("A pair of pink ballet shoes hung up by their ribbons")
def gym_ballet_shoes():
    pink, inside, sole = "#efc3ba", "#d9a99c", "#c99a8f"
    out = []
    for side in (-1, 1):
        foot = []

        def at(j, i):
            # Along the shoe from the toe, 0, down, to the heel, 1, up. Its opening is at the front.
            a = math.tau * i
            y = -0.108 + 0.216 * j
            wide = 0.03 * (math.sin(math.pi * min(1, 0.09 + j * 0.86)) ** 0.42) * (1 - 0.18 * step(0.35, 0.8, j))
            deep = 0.026 * (math.sin(math.pi * min(1, 0.1 + j * 0.84)) ** 0.4)
            c = math.cos(a)
            z = c * deep
            if c > 0.1: # The opening, cut low over the toes.
                z -= (c - 0.1) * 0.036 * step(0.33, 0.44, j) * step(1.0, 0.93, j)
            return (math.sin(a) * wide, y, z)
        shoe = skin(16, 16, at)
        foot.append(tint(shoe, lambda p, n: inside if p.y > -0.03 and p.y < 0.095 and n.z > 0.5 and abs(p.x) < 0.02 else (sole if n.z < -0.9 and abs(p.x) < 0.014 else mix(pink, "#ffffff", 0.18 * step(-0.05, -0.1, p.y))), 0.42))
        rim = [(0.0225 * math.sin(t) * (1.02 if math.cos(t) > 0 else 0.9), 0.033 + 0.066 * -math.cos(t), 0.0065 + 0.006 * abs(math.sin(t))) for t in [math.tau * k / 14 for k in range(14)]]
        foot.append(tint(tube(rim, 0.0022, 4, closed=True, steps=1), mix(pink, "#a06058", 0.25), 0.5))
        foot.append(tint(tube([(-0.006, -0.034, 0.013), (0, -0.031, 0.017), (0.007, -0.036, 0.014)], 0.0016, 4, steps=1), pink, 0.4))
        for thing in foot:
            place(thing, (side * 0.045, -0.3, 0.04 + side * 0.012), (0, -side * 14, side * 6))
        out += foot
        for path in ([(side * 0.05, -0.225, 0.04), (side * 0.03, -0.1, 0.034), (side * 0.004, 0.012, 0.03)], [(side * 0.06, -0.24, 0.045), (side * 0.05, -0.13, 0.05), (side * 0.034, -0.27, 0.075), (side * 0.028, -0.36, 0.078)]):
            band = skin(8, 1, lambda j, i, path=path: tuple(a + b for a, b in zip(kit_way(path, j), ((i - 0.5) * 0.011, 0, 0.002 * math.sin(j * 9)))), False)
            solid = band.modifiers.new("thick", "SOLIDIFY")
            solid.thickness = 0.0012
            apply(band)
            out.append(tint(band, mix(pink, "#ffffff", 0.15), 0.35))
    return {"Shoes": out}


def kit_way(path, t):
    """A smooth way through some points."""
    t *= len(path) - 1
    i = min(int(t), len(path) - 2)
    t -= i
    p = [path[max(0, i - 1)], path[i], path[i + 1], path[min(len(path) - 1, i + 2)]]
    return tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p))


if __name__ == "__main__":
    make()
