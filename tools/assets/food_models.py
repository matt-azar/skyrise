#!/usr/bin/env python3
"""Shapes the food of the restaurant, the casino, the diner and wherever else it fits.

  tools/assets/food_models.py [NAME...]    Makes all of it, or some, as art/models/food_NAME/

Built with shape_kit. The colors are in the points and there are no pictures, so that a script can
join any of it into one mesh. Heaps and bunches are one model each, for props placed from data.
"""
import sys
from shape_kit import *
import shape_kit as kit

FOODS = {}


def food(description):
    def keep(make):
        FOODS[make.__name__.rstrip("_")] = (make, description)
        return make
    return keep


# --- Color in the points

_plain_shade = kit._shade


def _shade_and_tint(things, strength):
    _plain_shade(things, strength)
    for thing in things:
        data = thing.data
        while data.uv_layers:
            data.uv_layers.remove(data.uv_layers[0])
        tints = data.attributes.get("tint")
        if tints is None:
            continue
        shade = data.color_attributes["Color"]
        for loop in data.loops:
            r, g, b = tints.data[loop.vertex_index].vector
            s = shade.data[loop.index].color[0]
            shade.data[loop.index].color = (r * s, g * s, b * s, 1)
        data.attributes.remove(data.attributes["tint"])


kit._shade = _shade_and_tint


def rgb(color):
    return tuple(int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)) if isinstance(color, str) else tuple(color)


def mix(a, b, t):
    a, b, t = rgb(a), rgb(b), max(0.0, min(1.0, t))
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def step(low, high, x):
    t = max(0.0, min(1.0, (x - low) / (high - low)))
    return t * t * (3 - 2 * t)


def speck(p, grain, seed=0.0):
    """Even noise from 0 to 1, in lumps about `grain` meters wide."""
    return noise.noise(Vector(p) / grain + Vector((seed * 7.31, seed * 3.7, seed * 1.9))) * 0.5 + 0.5


def tint(thing, color, rough=0.6):
    """`color` is a color, or a function of a point and the way it faces."""
    data = thing.data
    data.update()
    old = data.attributes.get("tint")
    if old:
        data.attributes.remove(old)
    made = data.attributes.new("tint", "FLOAT_VECTOR", "POINT")
    for v in data.vertices:
        made.data[v.index].vector = [kit._linear(c) for c in rgb(color(v.co, v.normal) if callable(color) else color)]
    paint(thing, "#ffffff", rough, fit="keep")
    return thing


def mottled(a, b, grain, seed=0.0, low=0.3, high=0.7):
    return lambda p, n: mix(a, b, step(low, high, speck(p, grain, seed)))


# --- Shapes

def ball(size, at=(0, 0, 0), sides=12, rings=8, turn=(0, 0, 0), change=None):
    """An egg about its middle. `change(way)` gives how far that point goes, from 1."""
    if isinstance(size, (int, float)):
        size = [size] * 3
    points, faces = [(0, -1, 0)], []
    for j in range(1, rings):
        a = math.pi * j / rings
        points += [(math.sin(a) * math.sin(math.tau * i / sides), -math.cos(a), math.sin(a) * math.cos(math.tau * i / sides)) for i in range(sides)]
    points.append((0, 1, 0))
    last = len(points) - 1
    for i in range(sides):
        n = (i + 1) % sides
        faces += [(0, 1 + n, 1 + i), (last, last - sides + i, last - sides + n)]
        for j in range(rings - 2):
            a = 1 + j * sides
            faces.append((a + i, a + n, a + sides + n, a + sides + i))
    placed = []
    for p in points:
        far = change(Vector(p)) if change else 1
        placed.append((p[0] * far * size[0] / 2, p[1] * far * size[1] / 2, p[2] * far * size[2] / 2))
    return place(mesh(placed, faces, "ball", 80), at, turn)


def skin(rows, columns, at, closed=True):
    """A smooth sheet of rows, `at(row, column)` from 0 to 1. Closed sheets join at the sides."""
    count = columns if closed else columns + 1
    points = [at(j / rows, i / columns) for j in range(rows + 1) for i in range(count)]
    faces = [(j * count + i, j * count + (i + 1) % count, (j + 1) * count + (i + 1) % count, (j + 1) * count + i) for j in range(rows) for i in range(columns)]
    return mesh(points, faces, "skin", 80)


def leaf(long, wide, at, turn, curl=0.3, cup=0.2, ruffle=0.0, rows=4, seed=0, thick=0.0012):
    """A leaf from its stalk at `at`, lying along -z before turning, seen from both sides."""
    def point(j, i):
        w = wide / 2 * math.sin(math.pi * min(1, 0.08 + j * 0.9)) ** 0.7
        x = (i - 0.5) * 2 * w
        y = curl * long * j * j - cup * abs(x) * 0.0 + cup * x * x / max(wide, 1e-4) * 2 + ruffle * math.sin(j * 17 + i * 9 + seed)
        return (x, y, -j * long)
    top = skin(rows, 3, point, False)
    solid = top.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = thick
    kit.apply(top)
    top["smooth"] = 80
    return place(top, at, turn)


def scatter(n, radius, seed=0):
    """Places in a low heap: x, z and how far out, from 0 to 1, the middle first."""
    for i in range(n):
        d = math.sqrt((i + 0.35) / n)
        yield i, radius * d * math.cos((i + seed) * 2.39996), radius * d * math.sin((i + seed) * 2.39996), d


R = random.uniform


# --- The cold larder

def _ham_far(t):
    return (0.02 + 0.098 * step(0.08, 0.7, t)) * math.sqrt(max(1 - (max(t - 0.7, 0) / 0.3005) ** 2, 0))


@food("A cured ham on its hook, in a net")
def ham():
    def at(j, i):
        a, t = math.tau * i, j
        r = _ham_far(t) * (1 + 0.16 * math.sin(a) + 0.05 * math.sin(2 * a + 4 * t))
        r *= 1 - 0.05 * abs(math.sin(a * 4 + t * 26)) * step(0.15, 0.4, t)
        return (math.sin(a) * r + 0.03 * math.sin(t * 2.5), -0.08 - t * 0.54, math.cos(a) * r * 0.76)
    body = skin(17, 16, at)
    bend(body, lambda x, y, z: (x, y, z) if y > -0.6199 else (x, y, z))
    rough_up(body, 0.003, 0.03)
    dark = mottled("#5e2c18", "#9a5a2e", 0.035)
    tint(body, lambda p, n: mix(mix(dark(p, n), "#d9b283", 0.75 * step(0.45, 0.75, speck(p, 0.09, 3))), "#4a2413", step(-0.2, -0.09, p.y)), 0.5)
    for turn in range(2): # The net: strings that wind both ways.
        for k in range(4):
            path = []
            for s in range(15):
                t = 0.17 + 0.8 * s / 14
                a = (k / 4 + (t if turn else -t) * 0.62) * math.tau
                x, y, z = at(t, a / math.tau)
                c = 0.03 * math.sin(t * 2.5)
                path.append(((x - c) * 1.035 + c, y, z * 1.035))
            tint(tube(path, 0.0019, 3, steps=1, caps=False), "#d8c8a0", 0.9)
    tint(tube([(0, -0.05, 0), (0.014, -0.075, 0.018), (0.0, -0.1, 0.026), (-0.016, -0.08, 0.016), (0, -0.05, 0)], 0.0035, 5, steps=2), "#cbb88e", 0.9)
    tint(ball([0.034, 0.04, 0.03], (0.004, -0.085, 0), 8, 6), "#d8c6a0", 0.7)
    _hook()


def _hook():
    paint(tube([(0, 0.03, 0), (0.012, 0.036, 0), (0.017, 0.02, 0), (0, 0, 0), (0, -0.03, 0), (-0.008, -0.052, 0), (0.004, -0.06, 0), (0.012, -0.05, 0)], 0.0034, 5, steps=2), "#6a6c6e", 0.4, 0.8)


@food("Smoked sausages hung in links")
def sausages():
    for k in range(5):
        way = 1 if k % 2 == 0 else -1
        for side in ((1, -1) if k in (1, 3) else (way,)):
            top = Vector((0, -0.07 - k * 0.088, 0))
            z = 0.02 * math.cos(k * 1.9)
            path = [top, top + Vector((side * 0.02, -0.014, z * 0.4)), top + Vector((side * 0.044, -0.05, z)), top + Vector((side * 0.046, -0.09, z)), top + Vector((side * 0.024, -0.125, z * 0.6)), top + Vector((side * 0.012, -0.135, z * 0.4))]
            link = tube(path, [0.004, 0.015, 0.0215, 0.0215, 0.014, 0.003], 9, steps=2)
            rough_up(link, 0.0016, 0.012, k)
            base = ["#6d2a1e", "#7d3524", "#642318"][k % 3]
            tint(link, lambda p, n: mix(mix(base, "#a9583a", 0.7 * step(0.5, 0.8, speck(p, 0.012))), "#e0b79a", 0.55 * step(0.68, 0.8, speck(p, 0.007, 5))), 0.35)
        tint(tube([top + Vector((0.006, 0.004, 0.004)), top + Vector((-0.006, 0, 0.005)), top + Vector((0, -0.004, -0.006))], 0.003, 5, closed=True, steps=2), "#d8c8a0", 0.9)
    tint(tube([(0, -0.045, 0), (0.002, -0.25, 0), (0, -0.42, 0)], 0.0025, 4, steps=2), "#cbb88e", 0.9)
    _hook()


def _garlic(at, turn, size=0.052, seed=0):
    def far(w):
        a = math.atan2(w.x, w.z)
        lobes = 1 + 0.085 * abs(math.cos(a * 3.5 + seed)) ** 0.6 - 0.05
        return lobes * (1 if w.y < 0.3 else 1 + 0.35 * step(0.6, 1, w.y))
    bulb = ball([size, size * 0.92, size], (0, 0, 0), 14, 7, change=far)
    place(bulb, at, turn)
    base, stripe = random.choice(("#f1e8da", "#eadccd", "#f4eee2")), random.choice(("#b98a9a", "#c7a3a8", "#d8c4b4"))
    tint(bulb, lambda p, n: mix(base, stripe, 0.7 * step(0.52, 0.72, speck((p.x * 6, p.y, p.z * 6), 0.03, seed))), 0.55)
    return bulb


@food("Garlic in a braid")
def garlic_braid():
    for k in range(13):
        a = k * 2.2
        _garlic((math.cos(a) * 0.03, -0.1 - k * 0.022, math.sin(a) * 0.026), (math.degrees(math.sin(a)) * 0.75, 0, -math.degrees(math.cos(a)) * 0.75), R(0.044, 0.056), k)
    _braid(-0.05, -0.39, "#cdb98a")
    _hook()


def _braid(top, low, color, wide=0.009):
    for q in range(3):
        path = [(wide * math.sin(s * 1.3 + q * math.tau / 3), top + (low - top) * s / 14, wide * 0.7 * math.sin(s * 2.6 + q * math.tau * 2 / 3)) for s in range(15)]
        tint(tube(path, 0.0052, 4, steps=1), mottled(color, "#9a7f4c", 0.02, q), 0.9)
    for s in range(5):
        tint(tube([(0, top - 0.005, 0), (R(-0.02, 0.02), top + 0.03, R(-0.02, 0.02)), (R(-0.04, 0.04), top + 0.055, R(-0.03, 0.03))], [0.003, 0.002, 0.0008], 3, steps=1), "#c4ad78", 0.9)


def _onion(at, turn, size, red=False, seed=0, sides=11):
    bulb = ball([size, size * 0.92, size], (0, 0, 0), sides, 7, change=lambda w: 1 + 0.32 * step(0.82, 1, w.y) + 0.1 * step(0.85, 1, -w.y) + 0.02 * math.sin(math.atan2(w.x, w.z) * 5))
    a, b = (("#6b2338", "#93405a") if red else ("#b06a2c", "#d09a52"))
    def color(p, n):
        ribs = math.sin(math.atan2(p.x, p.z) * 11 + seed + 2 * speck(p, 0.05))
        c = mix(a, b, 0.5 + 0.45 * ribs)
        return mix(c, "#7a5a34" if not red else "#c9a59a", step(0.36, 0.5, abs(p.y) / size) * 0.7)
    tint(bulb, color, 0.35)
    return place(bulb, at, turn)


@food("Onions hung on a string")
def onion_braid():
    for k in range(12):
        a = k * 2.2
        _onion((math.cos(a) * 0.04, -0.1 - k * 0.07, math.sin(a) * 0.026), (math.degrees(math.sin(a)) * 0.6, 0, -math.degrees(math.cos(a)) * 0.6), R(0.066, 0.082), False, k)
    _braid(-0.03, -0.9, "#b79a66")


@food("Red onions hung on a string")
def onion_braid_red():
    for k in range(12):
        a = k * 2.2 + 1
        _onion((math.cos(a) * 0.04, -0.1 - k * 0.07, math.sin(a) * 0.026), (math.degrees(math.sin(a)) * 0.6, 0, -math.degrees(math.cos(a)) * 0.6), R(0.064, 0.08), True, k)
    _braid(-0.03, -0.9, "#a88c5e")


# --- Heaps. The origin is where the heap rests, and most are 0.3 m across.

def heap(n, radius, high, make, seed=0):
    for i, x, z, d in scatter(n, radius, seed):
        make(i, (x, high * (1 - d * d), z), (R(-70, 70), R(0, 360), R(-70, 70)))


@food("A heap of potatoes")
def potatoes():
    def one(i, at, turn):
        size = R(0.062, 0.085)
        it = ball([size * R(1.15, 1.45), size * 0.82, size], (0, 0, 0), 10, 7)
        rough_up(it, 0.006, 0.035, i)
        tint(it, lambda p, n: mix(mix("#b48f56", "#d0ad74", speck(p, 0.02, i)), "#7d5c34", 0.8 * step(0.6, 0.8, speck(p, 0.011, i + 9))), 0.85)
        place(it, at, turn)
    heap(15, 0.13, 0.085, one)


@food("A heap of yellow and red onions")
def onions():
    heap(12, 0.15, 0.08, lambda i, at, turn: _onion(at, turn, R(0.075, 0.095), i % 3 == 1, i, 12))


@food("A heap of red and green apples")
def apples():
    heap(15, 0.19, 0.075, lambda i, at, turn: _apple(at, (turn[0] * 0.6, turn[1], turn[2] * 0.6), R(0.072, 0.084), i))


def _apple(at, turn, size, i=0):
    def far(w):
        up = max(0, w.y)
        return 1 - 0.36 * step(0.8, 1, up) - 0.22 * step(0.86, 1, -w.y) + 0.03 * math.cos(math.atan2(w.x, w.z) * 5) * abs(w.y)
    it = ball([size, size * 0.92, size], (0, 0, 0), 12, 9, change=far)
    ground, blush = [("#c9b44a", "#a01f1e"), ("#a7b04a", "#7f9434"), ("#d2a23c", "#b4381f")][i % 3]
    tint(it, lambda p, n: mix(mix(ground, blush, step(0.3, 0.6, speck((p.x, p.y * 0.4, p.z), 0.04, i))), "#6d6a2e", step(0.3, 0.42, p.y / size) * (1 - step(0.006, 0.02, math.hypot(p.x, p.z)))), 0.3)
    stem = tint(tube([(0, size * 0.27, 0), (0.002, size * 0.42, 0), (0.005, size * 0.56, 0.001)], [0.0011, 0.001, 0.0017], 4, steps=1), "#5a4024", 0.8)
    place(stem, at, turn)
    return place(it, at, turn)


@food("A bunch of carrots with their greens, along z")
def carrots():
    n = 8
    for i in range(n):
        long, r, x = R(0.17, 0.22), R(0.013, 0.017), (i % 4 - 1.5) * 0.034 + R(-0.004, 0.004)
        y, yaw = 0.017 + 0.026 * (i // 4), (i % 4 - 1.5) * -5 + R(-4, 4)
        root = skin(9, 8, lambda j, k: (math.sin(math.tau * k) * _carrot(j, r, long), math.cos(math.tau * k) * _carrot(j, r, long), -j * long))
        rough_up(root, 0.0012, 0.01, i)
        tint(root, lambda p, n: mix(mix("#d86a1e", "#ea8c34", speck(p, 0.03, i)), "#a24a14", 0.55 * step(0.55, 0.75, speck((p.x * 0.3, p.y * 0.3, p.z), 0.006, i))), 0.5)
        place(root, (x, y, 0.09), (0, 180 + yaw, 0))
        place(root, (0, 0, 0.0), (0, 0, 0))
        for s in range(3):
            tip = (x + R(-0.045, 0.045), y + R(0.0, 0.045), -0.1 + R(-0.05, 0.02) + 0.18 * 0)
            foot = (x, y, 0.09)
            tint(tube([foot, ((tip[0] + x) / 2, y + 0.012, 0.0), tip], [0.0026, 0.002, 0.001], 3, steps=1), "#6d8f3a", 0.7)
            for q in range(2):
                t = 0.55 + q * 0.42
                p = (x + (tip[0] - x) * t, y + 0.014 + (tip[1] - y) * t * 0.6, 0.09 + (tip[2] - 0.09) * t)
                tint(leaf(0.07, 0.042, p, (R(-10, 40), R(-50, 50), R(-60, 60)), 0.2, rows=2), mottled("#3f6d24", "#6d9a3c", 0.02, s), 0.75)


def _carrot(j, r, long):
    return r * (1 - 0.72 * j ** 1.3) * (0.55 + 0.45 * step(0, 0.05, j)) * (1 if j < 0.999 else 0.08)


@food("Five leeks side by side, along z")
def leeks():
    for i in range(5):
        x, yaw = (i - 2) * 0.042, R(-5, 5)
        stalk = tube([(0, 0, 0.17), (0, 0, 0.155), (0, 0, 0.02), (0, 0.002, -0.08), (0, 0.005, -0.13)], [0.012, 0.0175, 0.0155, 0.0175, 0.02], 9, steps=2)
        tint(stalk, lambda p, n: mix("#f2f0dc", "#8fae62", step(0.02, -0.12, p.z) if False else 1 - step(-0.13, 0.03, p.z)), 0.4)
        place(stalk, (x, 0.02, 0), (0, yaw, 0))
        for k in range(8):
            tint(tube([(0, 0.0, 0.17), (R(-0.012, 0.012), R(-0.012, 0.01), 0.2)], [0.0012, 0.0005], 3, steps=1), "#e2d9bc", 0.9)
            kit.place(bpy.context.scene.objects[-1], (x, 0.02, 0), (0, yaw, 0))
        for k in range(5):
            blade = leaf(R(0.16, 0.22), 0.036, (0, 0.002 * k, -0.11), (0, (k - 2) * 9, (k - 2) * 28), R(-0.12, 0.16), 0.9, rows=4, thick=0.002)
            tint(blade, lambda p, n: mix("#7fa257", "#2f5f3a", 1 - step(-0.28, -0.13, p.z)), 0.55)
            place(blade, (x, 0.02, 0), (0, yaw, 0))


def _cabbage(at, turn, size, i=0, red=False):
    a, b, vein = ("#5c2a4c", "#84496c", "#c9a0b4") if red else ("#4f7d3a", "#9dbb6a", "#d5e0b0")
    core = ball(size * 0.86, (0, 0, 0), 9, 6)
    tint(core, mix(b, "#ffffff", 0.12), 0.6)
    parts = [core]
    for k in range(9):
        around, up = k * 137.5, (8 + 9 * k)
        far = size * (0.5 - 0.006 * k)
        def at_leaf(j, s):
            w = (s - 0.5) * 1.55 * math.sin(math.pi * (0.12 + 0.8 * j)) ** 0.6
            lift = -0.5 + j * 1.5
            r = far * (1 + 0.13 * step(0.55, 1, j) * (1 - k / 14) + 0.03 * math.sin(s * 25 + k) * step(0.4, 1, j) + 0.018 * math.sin(j * 19 + k) * math.sin(s * 21))
            return (r * math.cos(lift) * math.sin(w), r * math.sin(lift), r * math.cos(lift) * math.cos(w))
        sheet = skin(4, 6, at_leaf, False)
        sheet["smooth"] = 80
        def color(p, n):
            w = math.atan2(p.x, p.z)
            lift = math.asin(max(-1, min(1, p.y / max(p.length, 1e-5))))
            ribs = max(1 - abs(w) * 9, 0.8 * (1 - abs((abs(w) * 1.6 - (lift + 0.5) + 8) % 0.42 - 0.21) * 14) * step(0, 0.2, abs(w)))
            return mix(mix(b, a, step(0.2, 0.9, 0.35 + 0.6 * step(0.5, 1.0, abs(w) + lift * 0.4) - 0.03 * k + 0.2 * speck(p, 0.03))), vein, 0.75 * max(0, ribs))
        tint(sheet, color, 0.6)
        place(sheet, (0, 0, 0), (-up * 0.55, around, 0))
        parts.append(sheet)
    for part in parts:
        place(part, at, turn)


@food("Savoy and red cabbages in a heap")
def cabbages():
    for i, (x, z) in enumerate(((-0.09, 0.07), (0.1, 0.05), (0.0, -0.11))):
        _cabbage((x, 0.08, z), (R(-50, 50), R(0, 360), R(-30, 30)), R(0.16, 0.18), i, i == 1)
    _cabbage((0.01, 0.19, 0.01), (25, 40, 10), 0.165, 3)


@food("A ribbed orange pumpkin")
def pumpkin():
    def far(w):
        a = math.atan2(w.x, w.z)
        return (1 - 0.13 * (1 - abs(math.sin(a * 5))) ** 2.2 * math.sqrt(max(0, 1 - w.y * w.y) + 0.1)) * (1 - 0.3 * step(0.75, 1, w.y) - 0.1 * step(0.8, 1, -w.y))
    it = ball([0.34, 0.25, 0.32], (0, 0.115, 0), 40, 12, change=far)
    rough_up(it, 0.004, 0.08)
    tint(it, lambda p, n: mix(mix("#b9551a", "#dc8430", 0.75 * speck(p, 0.05) + 0.25 * abs(math.sin(math.atan2(p.x, p.z) * 5))), "#a89a62", 0.5 * step(0.62, 0.8, speck(p, 0.03, 4))), 0.45)
    stem = loft([[(math.sin(math.tau * i / 10) * r * (1 + 0.25 * (i % 2)) + dx, y, math.cos(math.tau * i / 10) * r * (1 + 0.25 * (i % 2)) + dz) for i in range(10)] for r, y, dx, dz in ((0.034, 0.2, 0, 0), (0.019, 0.225, 0.002, 0), (0.015, 0.255, 0.01, 0.003), (0.019, 0.28, 0.024, 0.006))])
    tint(stem, mottled("#6d7440", "#9a8a56", 0.02), 0.85)


@food("Button mushrooms in a heap")
def mushrooms():
    def one(i, at, turn):
        size = R(0.036, 0.048)
        brown = i % 3 == 1
        cap = lathe([[0.32 * size, -0.02 * size], [0.44 * size, -0.1 * size], [0.5 * size, 0.06 * size], [0.45 * size, 0.27 * size], [0.27 * size, 0.42 * size], [0, 0.46 * size]], sides=11, sharp=80)
        tint(cap, lambda p, n: mix("#b98a5c" if brown else "#efe8d8", "#8a5a34" if brown else "#d0bd9c", 0.8 * step(0.5, 0.8, speck(p, 0.012, i))), 0.6)
        under = lathe([[0, -0.55 * size], [0.17 * size, -0.55 * size], [0.15 * size, -0.2 * size], [0.19 * size, 0.0], [0.34 * size, -0.02 * size]], sides=9, sharp=60)
        tint(under, lambda p, n: mix("#f2ead8", "#9a7658", step(-0.12, -0.0, p.y / size)), 0.8)
        for part in (cap, under):
            place(part, at, (turn[0], turn[1], turn[2]))
    heap(16, 0.085, 0.06, one)


@food("Brown and white eggs in a heap")
def eggs():
    def one(i, at, turn):
        it = ball([0.044, 0.057, 0.044], (0, 0, 0), 11, 8, change=lambda w: 1 - 0.07 * w.y)
        shell = ("#e6c8a4", "#d9ae84", "#efe2cd", "#e2bd96")[i % 4]
        tint(it, lambda p, n: mix(shell, "#b98a60", 0.35 * step(0.66, 0.78, speck(p, 0.004, i))), 0.5)
        place(it, at, (90 + R(-25, 25), turn[1], 0))
    heap(11, 0.08, 0.042, one)


# --- Bread

def loaf_skin(long, wide, high, cuts, seed=0, sides=14, rows=20, slant=0.5, ends=0.55, pale="#e8c486"):
    """A loaf along x with slashes across its top."""
    def slash(x, w):
        """How deep in a cut this is, from 0 to 1. w is around, 0 at the top."""
        if not cuts:
            return 0
        u = (x / long + 0.5) * cuts - w * slant
        near = abs(u - math.floor(u) - 0.5) * 2
        return step(0.62, 0.95, near) * step(1.25, 0.8, abs(w)) if False else step(0.6, 0.95, near) * (1 - step(0.7, 1.1, abs(w))) * (1 - step(0.4, 0.48, abs(x / long)))
    def at(j, i):
        x = (j - 0.5) * long
        a = math.tau * i
        w = math.atan2(math.sin(a), math.cos(a))
        r = max(1e-3, 1 - abs(2 * j - 1) ** (2 / ends)) ** 0.5
        lift = slash(x, w)
        r2 = r * (1 + 0.07 * (1 - lift) * (1 if cuts and abs(w) < 1 else 0) - 0.05 * lift)
        y = math.cos(a) * r2
        return (x, high * (0.42 + 0.58 * y if y > 0 else 0.42 + 0.42 * y / max(r, 1e-3) * min(r * 1.4, 1)), math.sin(a) * r2 * wide / 2)
    it = skin(rows, sides, at)
    rough_up(it, wide * 0.02, 0.03, seed)
    def color(p, n):
        w = math.atan2(p.z / (wide / 2), (p.y - 0.42 * high) / (high * 0.58))
        c = mix("#8e4c1c", "#c98540", step(0.25, 0.75, speck(p, 0.03, seed)))
        c = mix(c, "#dcaa62", 0.7 * step(1.0, 2.2, abs(w)))
        c = mix(c, pale, 0.9 * slash(p.x, w))
        return mix(c, "#f4e6c8", 0.5 * step(0.6, 0.78, speck(p, 0.014, seed + 5)))
    return tint(it, color, 0.75)


@food("A short thick loaf with slashes, along x")
def loaf():
    loaf_skin(0.3, 0.14, 0.11, 4, 2, 16, 26, 0.5, 0.62)


@food("Long loaves standing in a basket, 0.4 across")
def loaves():
    for k in range(7):
        a = k * 0.9
        far = 0.0 if k == 0 else 0.1
        loaf_skin(R(0.6, 0.72), 0.078, 0.066, 6, k, 9, 24, 0.9, 0.3)
        it = bpy.context.scene.objects[-1]
        place(it, (0, 0, 0), (R(0, 360), 0, 0))
        place(it, (far * math.cos(a) * 0.9, 0.34, far * math.sin(a) * 0.9), (0, 0, 90))
        lean = 7 if k else 2
        place(it, (0, 0, 0), (math.sin(a) * lean, 0, -math.cos(a) * lean))


def _roll(at, size, i, sides=14):
    it = ball([size, size * 0.66, size], (0, 0, 0), sides, 9, change=lambda w: (1 if w.y > -0.3 else 1 - 0.18 * step(0.3, 1, -w.y)) * (1 - 0.1 * (1 - step(0.0, 0.22, min(abs(w.x + w.z * 0.2), abs(w.z - w.x * 0.2)))) * step(0.35, 0.8, w.y)))
    tint(it, lambda p, n: mix(mix("#a85c20", "#cf8f44", step(0.25, 0.75, speck(p, 0.025, i))), "#f0d09a", max(0.85 * step(0.02, 0.3, -p.y / size), 0.55 * (1 - step(0.02, 0.09, min(abs(p.x + p.z * 0.2), abs(p.z - p.x * 0.2)) / size)) * step(0.1, 0.25, p.y / size))), 0.55)
    return place(it, (at[0], at[1] + size * 0.31, at[2]), (0, i * 71, 0))


@food("A dinner roll, 0.08 across")
def roll():
    _roll((0, 0, 0), 0.08, 0, 16)


# --- The cooked. Each is one helping, 0.16 across or so, with its height in what is said of it.

@food("Flapjacks with butter, 0.033 high")
def flapjacks():
    for i in range(3):
        r, y = 0.086 - 0.003 * i, 0.011 * i
        def edge(a):
            return 1 + 0.03 * math.sin(3 * a + i * 2) + 0.02 * math.sin(7 * a + i)
        rings = [(0.94, 0), (1.0, 0.0035), (1.0, 0.0075), (0.95, 0.0108), (0.8, 0.0115), (0.45, 0.0118)]
        it = loft([[(math.sin(math.tau * k / 26) * r * q * edge(math.tau * k / 26), y + h + 0.0012 * math.sin(math.tau * k / 26 * 2 + i), math.cos(math.tau * k / 26) * r * q * edge(math.tau * k / 26)) for k in range(26)] for q, h in rings], smooth=80)
        place(it, (0.004 * i, 0, -0.003 * i))
        tint(it, lambda p, n: mix("#efd29a", mix("#a8601f", "#c98a3c", step(0.3, 0.7, speck(p, 0.02, i))), step(0.2, 0.75, abs(n.y)) * (1 - 0.6 * step(0.9, 1.0, math.hypot(p.x, p.z) / r))), 0.7)
    tint(box([0.025, 0.009, 0.023], (0.008, 0.0335, 0.0), 0.003, 2, (4, 20, 3)), "#f6dc7c", 0.25)
    pool = skin(3, 20, lambda j, i: ((0.001 + j * 0.05 * (1 + 0.32 * math.sin(math.tau * i * 3 + 1))) * math.sin(math.tau * i), 0.0348 - 0.0012 * j * j, (0.001 + j * 0.05 * (1 + 0.32 * math.sin(math.tau * i * 3 + 1))) * math.cos(math.tau * i)))
    tint(pool, "#8a4a12", 0.12)


@food("Mashed potatoes with gravy, 0.04 high")
def mash():
    def at(j, i):
        a = math.tau * i
        r = 0.088 * (1 - j) ** 0.75 if j < 1 else 0.0001
        swirl = 0.0035 * math.sin(a * 2 + j * 16) * (1 - abs(2 * j - 1))
        y = 0.04 * math.sin(j * math.pi / 2) ** 0.8 - 0.012 * step(0.68, 0.95, j)
        r *= 1 + 0.06 * math.sin(3 * a + 1) + 0.03 * math.sin(8 * a)
        return (math.sin(a) * r, y + swirl, math.cos(a) * r)
    it = skin(12, 24, at)
    rough_up(it, 0.0022, 0.012)
    tint(it, lambda p, n: mix("#f0e2b4", "#dcc58a", step(0.45, 0.8, speck(p, 0.012))), 0.6)
    pool = skin(4, 20, lambda j, i: ((1 - j) * 0.034 * (1 + 0.55 * max(0, math.sin(math.tau * i * 2.5)) ** 3) * math.sin(math.tau * i), 0.0325 - 0.011 * (1 - j) ** 3 * max(0, math.sin(math.tau * i * 2.5)) ** 3 + 0.0015, (1 - j) * 0.034 * (1 + 0.55 * max(0, math.sin(math.tau * i * 2.5)) ** 3) * math.cos(math.tau * i)))
    tint(pool, mottled("#6a3a16", "#7e4a20", 0.02), 0.15)


def _stew(high, sauce_low, sauce_high, lumps, rough=0.25):
    pool = skin(7, 22, lambda j, i: ((1 - j) * 0.084 * (1 + 0.05 * math.sin(math.tau * i * 3)) * math.sin(math.tau * i), high * 0.86 * math.sin((j ** 0.7) * math.pi / 2), (1 - j) * 0.08 * (1 + 0.05 * math.sin(math.tau * i * 4)) * math.cos(math.tau * i)))
    rough_up(pool, 0.002, 0.012)
    tint(pool, mottled(sauce_low, sauce_high, 0.015), rough)
    for i, x, z, d in scatter(lumps, 0.068):
        yield i, (x, high * 0.88 * math.cos(d * 1.25), z)


def _bean(at, turn, size, a, b, rough, i):
    it = ball([size, size * 0.6, size * 0.64], (0, 0, 0), 7, 5)
    bend(it, lambda x, y, z: (x, y, z + 5 * x * x / size * 0.35))
    tint(it, lambda p, n: mix(a, b, speck(p, 0.006, i)), rough)
    return place(it, at, turn)


@food("Chili with beans and peppers, 0.02 high")
def chili():
    for i, at in _stew(0.02, "#6a1e0c", "#8f3014", 32):
        if i % 3 == 0:
            it = ball([0.014, 0.01, 0.013], at, 7, 5, (R(0, 90), R(0, 360), 0))
            tint(rough_up(it, 0.002, 0.006, i), mottled("#5a2412", "#7e3a1c", 0.005, i), 0.6)
        elif i % 7 == 1:
            tint(box([0.009, 0.003, 0.007], at, 0.001, 1, (R(-40, 40), R(0, 360), 0)), random.choice(("#4f8a34", "#d8a02c")), 0.35)
        else:
            _bean(at, (R(-40, 40), R(0, 360), R(-40, 40)), 0.019, "#7a1f16", "#a03426", 0.25, i)


@food("Baked beans, 0.02 high")
def beans():
    for i, at in _stew(0.02, "#5a240c", "#7c3812", 40, 0.2):
        _bean(at, (R(-40, 40), R(0, 360), R(-40, 40)), 0.0185, "#b5703a", "#cf9458", 0.25, i)


@food("Macaroni and cheese, 0.03 high")
def mac():
    pool = skin(6, 18, lambda j, i: ((1 - j) * 0.078 * math.sin(math.tau * i), 0.022 * math.sin(j ** 0.7 * math.pi / 2), (1 - j) * 0.074 * math.cos(math.tau * i)))
    tint(pool, "#e08a1c", 0.3)
    for i, x, z, d in scatter(30, 0.068):
        y = 0.025 * math.cos(d * 1.2)
        turn = (R(-30, 30), R(0, 360), R(-30, 30))
        path = [(math.sin(t) * 0.012, math.cos(t) * 0.012 - 0.008, 0) for t in (-1.15, -0.4, 0.4, 1.15)]
        out = tube(path, 0.0058, 7, steps=1, caps=False)
        hole = [tint(ball([0.008, 0.001, 0.008], path[k], 6, 3, (0, 0, 66 if k else -66)), "#a85a10", 0.6) for k in (0, 3)]
        tint(out, lambda p, n: mix("#f4b23e", "#e89a28", speck(p, 0.008, i)), 0.3)
        for part in (out, *hole):
            place(part, (x, y + 0.003, z), turn)


@food("Cabbage slaw, 0.025 high")
def slaw():
    pool = skin(5, 16, lambda j, i: ((1 - j) * 0.072 * math.sin(math.tau * i), 0.019 * math.sin(j ** 0.7 * math.pi / 2), (1 - j) * 0.068 * math.cos(math.tau * i)))
    tint(pool, mottled("#dfe4b4", "#b9cd8e", 0.01), 0.5)
    for i, x, z, d in scatter(52, 0.068):
        y = 0.0215 * math.cos(d * 1.2)
        long = R(0.014, 0.024)
        path = [(-long, R(-0.003, 0.002), R(-0.005, 0.005)), (0, 0.004, 0), (long, R(-0.004, 0.002), R(-0.005, 0.005))]
        it = tube(path, 0.0017, 3, steps=2)
        bend(it, lambda x, y, z: (x, y, z * 1.6))
        tint(it, ("#f2f0d2", "#a9c774", "#e8ecc0", "#e27a30", "#cfe0a0", "#7a3a62" if i % 2 else "#f2f0d2")[i % 6], 0.35)
        place(it, (x, y, z), (R(-25, 25), R(0, 360), R(-20, 20)))


@food("Salisbury steak in gravy, 0.025 high")
def steak():
    def far(w):
        return 1 + 0.05 * math.sin(math.atan2(w.x, w.z) * 3 + 1)
    it = ball([0.17, 0.027, 0.122], (0, 0.0125, 0), 22, 8, change=far)
    bend(it, lambda x, y, z: (x, max(0, y), z))
    rough_up(it, 0.0028, 0.011)
    tint(it, lambda p, n: mix(mix("#4a2412", "#74421f", speck(p, 0.008)), "#26120a", 0.8 * step(0.82, 0.95, math.sin((p.x * 0.8 + p.z * 0.6) * 260) * 0.5 + 0.5) * step(0.4, 0.9, n.y)), 0.5)
    pool = skin(6, 26, lambda j, i: _gravy(1 - j, math.tau * i))
    tint(pool, mottled("#5e3012", "#824a20", 0.018), 0.14)
    for i in range(3):
        cap = lathe([[0.0, 0], [0.007, 0.0], [0.0085, 0.002], [0.006, 0.0045], [0, 0.0055]], sides=9, sharp=80)
        tint(cap, mottled("#a87a4c", "#7a4e2a", 0.006, i), 0.3)
        place(cap, (0.02 * (i - 1) + 0.006, 0.0268, 0.012 * (i % 2) - 0.006), (R(-14, 14), 0, R(-14, 14)))


def _gravy(q, a):
    r = q * (1 + 0.24 * max(0, math.sin(a * 3 + 0.7)) + 0.06 * math.sin(a * 5))
    x, z = math.sin(a) * r * 0.062, math.cos(a) * r * 0.042
    e = min(1, (x / 0.0855) ** 2 + (z / 0.061) ** 2)
    return (x, 0.0125 + 0.0142 * math.sqrt(max(0, 1 - e)) + 0.0014 * (1 - q ** 4), z)


def _drumstick(at, turn, size, i=0):
    """Fried chicken along x, its bone toward +x."""
    def spot(j, k):
        a = math.tau * k
        x = (j - 0.42) * 0.1
        r = 0.0245 * math.sin(math.pi * min(1, 0.02 + 0.98 * (j ** 0.62))) ** 0.75 + 0.0062 * step(0.7, 0.95, j) * (1 if j < 0.99 else 0.7)
        return (x, math.cos(a) * r, math.sin(a) * r * 1.08)
    meat = skin(13, 12, spot)
    rough_up(meat, 0.0042, 0.0095, i)
    rough_up(meat, 0.0016, 0.004, i + 5)
    tint(meat, lambda p, n: mix(mix("#8a4412", "#c47a2a", step(0.25, 0.7, speck(p, 0.009, i))), "#e6b060", 0.8 * step(0.6, 0.8, speck(p, 0.005, i + 3))), 0.7)
    bone = tint(tube([(0.05, 0, 0), (0.07, 0.0005, 0), (0.079, 0, 0)], [0.0048, 0.0042, 0.0062], 7, steps=2), mottled("#efe2c6", "#c9a878", 0.01, i), 0.5)
    knob = [tint(ball(0.0098, (0.0805, 0, q * 0.0036), 7, 5), "#e8d8b8", 0.5) for q in (-1, 1)]
    for part in (meat, bone, *knob):
        place(part, at, turn, size)


@food("Three fried drumsticks, 0.046 high")
def chicken():
    for i in range(3):
        a = math.tau * i / 3
        _drumstick((math.cos(a) * 0.026, 0.023, math.sin(a) * 0.026), (R(-20, 20), -math.degrees(a), 4), 0.98, i)


@food("Meatballs in tomato sauce, 0.036 high")
def meatballs():
    pool = skin(4, 26, lambda j, i: ((1 - j) * 0.088 * (1 + 0.07 * math.sin(math.tau * i * 3)) * math.sin(math.tau * i), 0.0065 * step(0, 0.25, j) + 0.0005, (1 - j) * 0.084 * (1 + 0.07 * math.sin(math.tau * i * 4 + 1)) * math.cos(math.tau * i)))
    tint(rough_up(pool, 0.0012, 0.01), mottled("#98240e", "#bb3a18", 0.012), 0.2)
    for i in range(6):
        a = math.tau * i / 5
        at = (math.cos(a) * 0.046, 0.0185, math.sin(a) * 0.046) if i < 5 else (0, 0.0175, 0)
        it = ball(0.035, (0, 0, 0), 12, 9)
        rough_up(it, 0.0026, 0.007, i)
        place(it, at)
        tint(it, lambda p, n: mix(mix("#4e2410", "#7c4422", speck(p, 0.006, i)), "#a82c10", 0.9 * step(0.45, 0.62, 0.62 * step(0.1, 0.9, n.y) + 0.5 * speck(p, 0.018, i + 2) - 0.12)), 0.35)
    for i, x, z, d in scatter(12, 0.06, 3): # Parsley
        tint(box([0.004, 0.0008, 0.003], (x, 0.0372 if d < 0.0 else 0.0082, z), 0, 1, (R(-20, 20), R(0, 360), 0)), "#4c7d2c", 0.6)


def _cob(at, yaw, i=0, long=0.18, thick=0.036):
    rows = 18
    def spot(j, k):
        a = math.tau * k
        x = (j - 0.5) * long
        r = thick / 2 * (1 - 0.12 * j - 0.6 * step(0.86, 1.0, j) - 0.2 * step(0.08, 0.0, j) if False else 1 - 0.1 * j - 0.62 * step(0.84, 1.0, j) - 0.12 * (1 - step(0, 0.06, j)))
        return (x, math.cos(a) * r, math.sin(a) * r)
    parts = []
    # Kernels: each a small pillow, four corners low and its middle high.
    points, faces, shade = [], [], []
    count = 11
    for j in range(rows):
        for k in range(count):
            corner = [spot((j + dj) / rows, (k + dk) / count) for dj, dk in ((0.03, 0.03), (0.97, 0.03), (0.97, 0.97), (0.03, 0.97))]
            tone = R(0, 1)
            low = [(p[0], p[1] * 0.93, p[2] * 0.93) for p in corner]
            mid = Vector(spot((j + 0.5) / rows, (k + 0.5) / count))
            high = [tuple(Vector(p).lerp(mid, 0.42) * 1.0) for p in corner]
            high = [(p[0], p[1] * 1.075, p[2] * 1.075) for p in high]
            n = len(points)
            points += low + high
            shade += [("#b97a14", tone)] * 4 + [("#f0c02e", tone)] * 4
            faces += [(n + a, n + (a + 1) % 4, n + 4 + (a + 1) % 4, n + 4 + a) for a in range(4)] + [(n + 4, n + 5, n + 6, n + 7)]
    it = mesh(points, faces, "cob", 85)
    kit._outward(it)
    tint(it, "#ffffff", 0.3)
    for index, (c, tone) in enumerate(shade):
        it.data.attributes["tint"].data[index].vector = [kit._linear(v) for v in mix(c, "#f8dc74" if index % 8 > 3 else "#c98a1c", tone * 0.7)]
    parts.append(it)
    parts.append(tint(ball([0.012, thick * 0.8, thick * 0.8], (-long / 2, 0, 0), 10, 6), mottled("#e8dcae", "#b9a868", 0.006), 0.8))
    for part in parts:
        place(part, at, (0, yaw, 0))


@food("Two cobs of corn with butter, 0.036 high")
def corn():
    for i in range(2):
        z = 0.022 * (i * 2 - 1)
        _cob((0, 0.018, z), 5 + 180 * i, i)
        tint(ball([0.02, 0.008, 0.016], (0.012 * (1 - 2 * i), 0.0365, z), 10, 6), "#f8e79a", 0.2)


@food("A square of cornbread, 0.043 high")
def cornbread():
    it = finer(box([0.12, 0.042, 0.12], (0, 0, 0), 0.007, 2), 2)
    bend(it, lambda x, y, z: (x, y * (1 - 1.6 * (x * x + z * z) / 0.12) if y > 0.02 else y, z))
    rough_up(it, 0.0016, 0.005)
    tint(it, lambda p, n: mix(mix("#dfa83e", "#c08a28", step(0.5, 0.8, speck(p, 0.004))), mix("#a8601c", "#c98434", speck(p, 0.02)), step(0.45, 0.85, abs(n.y))), 0.85)


@food("A slice of prime rib, 0.023 high")
def rib():
    def edge(a):
        return 1 + 0.07 * math.sin(2 * a + 0.6) + 0.05 * math.sin(3 * a)
    def ring(q, y):
        return [(math.sin(math.tau * k / 28) * 0.092 * q * edge(math.tau * k / 28), y, math.cos(math.tau * k / 28) * 0.066 * q * edge(math.tau * k / 28)) for k in range(28)]
    it = loft([ring(0.95, 0), ring(1, 0.005), ring(1, 0.018), ring(0.965, 0.0225), ring(0.9, 0.0232), ring(0.8, 0.023), ring(0.62, 0.0232), ring(0.4, 0.023), ring(0.18, 0.0232)], smooth=70)
    rough_up(it, 0.0009, 0.008)
    def color(p, n):
        a = math.atan2(p.x / 0.092, p.z / 0.066)
        q = math.hypot(p.x / 0.092, p.z / 0.066) / edge(a)
        c = mix("#b8443e", "#d0716a", speck(p, 0.02))
        c = mix(c, "#efd8bc", 0.85 * step(0.6, 0.72, speck(p, 0.012, 2)) * step(0.15, 0.5, q))
        c = mix(c, "#9a6a50", step(0.72, 0.85, q))
        c = mix(c, "#f0dcb4", step(0.86, 0.9, q) * step(-0.3, 0.3, math.sin(a + 0.6)))
        return mix(c, "#4a2210", step(0.955, 0.985, q))
    tint(it, color, 0.4)
    tint(ball([0.05, 0.02, 0.022], (-0.098, 0.011, 0.01), 10, 6, (0, 60, 0)), mottled("#e9dcc2", "#c9ae88", 0.01), 0.5)


@food("A roast joint of beef, cut at +x, 0.2 high")
def joint():
    def spot(j, k):
        a = math.tau * k
        x = -0.15 + j * 0.235
        r = (max(0, 1 - ((0.5 - min(j, 0.5)) * 2) ** 2.6)) ** 0.5 * (1 - 0.06 * step(0.5, 1, j))
        r *= 1 + 0.05 * math.sin(3 * a + 1) - 0.05 * abs(math.cos((j - 0.04) * math.pi * 5)) ** 12
        return (x, 0.093 + math.cos(a) * r * 0.093, math.sin(a) * r * 0.108)
    it = skin(24, 24, spot)
    rough_up(it, 0.0045, 0.02)
    tint(it, lambda p, n: mix(mix("#3e1a0c", "#7a3a18", step(0.25, 0.75, speck(p, 0.022))), "#c98c4c", 0.8 * step(0.3, 0.9, n.y) * step(0.48, 0.66, speck(p, 0.04, 3))), 0.4)
    def face(j, k):
        a, q = math.tau * k, 1 - j
        r = 0.94 * (1 + 0.05 * math.sin(3 * a + 1))
        return (0.0835 + 0.003 * math.sqrt(max(0, 1 - q * q)), 0.093 + math.cos(a) * r * q * 0.093, math.sin(a) * r * q * 0.108)
    cut_ = skin(8, 28, face)
    def color(p, n):
        q = math.hypot((p.y - 0.093) / 0.093, p.z / 0.108)
        c = mix("#b23c38", "#cc6a62", speck(p, 0.022))
        c = mix(c, "#f0dcc0", 0.9 * step(0.62, 0.72, speck(p, 0.02, 2)))
        c = mix(c, "#96604a", step(0.7, 0.84, q))
        c = mix(c, "#f0dcb4", 0.95 * step(0.84, 0.9, q) * step(-0.2, 0.3, p.y - 0.06))
        return mix(c, "#4a2210", step(0.92, 0.97, q))
    tint(cut_, color, 0.35)
    for k in range(4): # String
        j = 0.14 + k * 0.2
        path = [spot(j, s / 16) for s in range(16)]
        mid = Vector((path[0][0], 0.093, 0))
        tint(tube([mid + (Vector(p) - mid) * 1.014 for p in path], 0.0021, 4, closed=True, steps=1), "#d9c49a", 0.9)
    tint(tube([spot(0.05 + s / 12 * 0.9, 0.0) for s in range(13)], 0.0021, 4, steps=1), "#d9c49a", 0.9)


@food("A slice of cherry pie, its point toward -x, 0.04 high")
def pie():
    _pie(-0.5, 0.5, 0.075)


PIES = { # The dark and light of the filling, and of the berries at the cut.
    "cherry": ("#7e0e16", "#a81a22", "#8a0f18", "#c02430"),
    "berry": ("#2a0f2e", "#46183f", "#2c1138", "#5a2450"),
}


def _pie(a0, a1, shift, r=0.15, high=0.036, of="cherry"):
    dark, light, berry, shine = PIES[of]
    n = max(6, round_((a1 - a0) * 7))
    def arc(q, y, shrink=0.0):
        return [(math.cos(a0 + shrink + (a1 - a0 - 2 * shrink) * i / n) * r * q - shift, y, math.sin(a0 + shrink + (a1 - a0 - 2 * shrink) * i / n) * r * q) for i in range(n + 1)]
    def layer(rings, color, rough, wrinkle=0):
        point = [(-shift + 0.002, y, 0) for _, y in rings]
        points, faces, m = [], [], n + 2
        for (q, y), p in zip(rings, point):
            points += [p] + arc(q, y)
        for j in range(len(rings) - 1):
            faces += [(j * m + i, j * m + (i + 1) % m, (j + 1) * m + (i + 1) % m, (j + 1) * m + i) for i in range(m)]
        faces += [tuple(range(m)), tuple((len(rings) - 1) * m + i for i in range(m))]
        it = mesh(points, faces, "slice", 35)
        kit._outward(it)
        if wrinkle:
            rough_up(it, wrinkle, 0.01)
        return tint(it, color, rough)
    crust = lambda p, n: mix(mix("#a8621e", "#d69a48", step(0.25, 0.75, speck(p, 0.018))), "#f0cc8c", 0.5 * step(0.6, 0.8, speck(p, 0.008, 4)))
    layer([(0.84, 0), (0.86, 0.004), (0.87, 0.0055)], crust, 0.8)
    layer([(0.865, 0.0055), (0.9, high * 0.5), (0.915, high * 0.8)], mottled(dark, light, 0.012), 0.12)
    for i in range(9): # Cherries that show at the cut
        side = a0 if i % 2 else a1
        far = 0.3 + 0.058 * i
        x, z = math.cos(side) * r * far - shift, math.sin(side) * r * far
        tint(ball(0.0155, (x, 0.0125 + 0.006 * (i % 3), z), 8, 6), mottled(berry, shine, 0.008, i), 0.1)
    # The lid is a lattice of strips.
    for family in (0, 1):
        for k in range(-5, 6):
            off = k * 0.029
            way = Vector((math.cos(0.6), 0, math.sin(0.6))) if family else Vector((math.cos(-0.75), 0, math.sin(-0.75)))
            across = Vector((-way.z, 0, way.x))
            inside = []
            for s in range(-11, 12):
                p = across * off + way * (s / 11 * r * 0.93)
                a = math.atan2(p.z, p.x)
                if (a1 - a0 > 6.2 or a0 + 0.03 <= a <= a1 - 0.03) and p.length < r * 0.92:
                    inside.append((p.x - shift, high * 0.86 + 0.0022 * math.sin(s * 1.64 + (math.pi if (k + family) % 2 else 0)) + 0.002 * (1 - (p.length / r) ** 2), p.z))
            if len(inside) < 3:
                continue
            strip = tube(inside, 0.0068, 4, steps=1)
            bend(strip, lambda x, y, z: (x, high * 0.86 + (y - high * 0.86) * 0.62, z))
            tint(strip, crust, 0.6)
    rim = [(math.cos(a0 + (a1 - a0) * i / (n * 2)) * r * 0.955 - shift, high * 0.86 + 0.0022 * (i % 2), math.sin(a0 + (a1 - a0) * i / (n * 2)) * r * 0.955) for i in range(n * 2 + (0 if a1 - a0 > 6.2 else 1))]
    tint(tube(rim, [0.0088 + 0.0016 * (i % 2) for i in range(len(rim))], 7, closed=a1 - a0 > 6.2, steps=1), crust, 0.65)
    layer([(0.87, 0.002), (0.955, high * 0.82), (0.93, high * 0.84)], crust, 0.8) if a1 - a0 > 6.2 else None


@food("A slice of blackberry pie, its point toward -x, 0.04 high")
def pie_berry():
    _pie(-0.5, 0.5, 0.075, of="berry")


@food("A slice of lemon meringue pie, its point toward -x, 0.04 high")
def pie_lemon():
    r, shift, span = 0.15, 0.075, 0.5
    def side(y, tone_low, tone_high, low, high, q0, q1, rough, wave=0.0, top=None):
        """A wedge between two heights. Its sides are flat, as a knife leaves them."""
        n, m = 7, 9
        rows = []
        for a, z in [(-span + 2 * span * k / n, 0) for k in range(n + 1)]:
            rows.append(a)
        points, faces = [], []
        for y_ in (0, 1):
            for a in rows:
                for j in range(m + 1):
                    q = (0.02 + (q1 - 0.02) * j / m) if y_ else (0.02 + (q0 - 0.02) * j / m)
                    lift = wave * (0.5 + 0.5 * math.sin(q * 26 + 3 * math.sin(a * 7)) * math.cos(a * 11 + q * 9)) * math.sin(min(1, j / m * 1.02) * math.pi) ** 0.3 if y_ else 0
                    points.append((math.cos(a) * r * q - shift, (high if y_ else low) + lift, math.sin(a) * r * q))
        w = m + 1
        base = (n + 1) * w
        for i in range(n):
            for j in range(m):
                faces += [(i * w + j, (i + 1) * w + j, (i + 1) * w + j + 1, i * w + j + 1), (base + i * w + j, base + i * w + j + 1, base + (i + 1) * w + j + 1, base + (i + 1) * w + j)]
        for j in range(m):
            for i in (0, n):
                faces.append((i * w + j, i * w + j + 1, base + i * w + j + 1, base + i * w + j))
        for i in range(n):
            for j in (0, m):
                faces.append((i * w + j, (i + 1) * w + j, base + (i + 1) * w + j, base + i * w + j))
        it = mesh(points, faces, "wedge", 40)
        kit._outward(it)
        return tint(it, top or mottled(tone_low, tone_high, 0.012), rough)
    side(0, "#c98c40", "#e0b070", 0, 0.0045, 0.86, 0.88, 0.8)
    side(0, "#f0c22c", "#f7d650", 0.0046, 0.0185, 0.88, 0.89, 0.2)
    side(0, "", "", 0.0186, 0.028, 0.9, 0.8, 0.7, 0.0125, lambda p, n: mix("#fbf4e4", "#c9853c", 0.9 * step(0.0325, 0.0405, p.y) * step(0.2, 0.7, n.y) + 0.12 * step(0.3, 0.7, speck(p, 0.01))))
    rim = [(math.cos(-span + 2 * span * i / 14) * r * 0.955 - shift, 0.021 + 0.0022 * (i % 2), math.sin(-span + 2 * span * i / 14) * r * 0.955) for i in range(15)]
    crust = mottled("#b8742c", "#e2b064", 0.012)
    tint(tube(rim, [0.0088 + 0.0016 * (i % 2) for i in range(15)], 7, steps=1), crust, 0.65)
    wall = skin(1, 14, lambda j, i: (math.cos(-span + 2 * span * i) * r * (0.955 - 0.07 * j) - shift, 0.021 * (1 - j), math.sin(-span + 2 * span * i) * r * (0.955 - 0.07 * j)), False)
    tint(wall, crust, 0.8)


@food("A whole cherry pie, 0.3 across")
def pie_whole():
    _pie(0, math.tau, 0)


@food("Two fried eggs, sunny side up")
def fried_eggs():
    for i in range(2):
        def edge(a):
            return 1 + 0.1 * math.sin(2 * a + i) + 0.07 * math.sin(3 * a + 2 * i) + 0.03 * math.sin(7 * a)
        white = skin(6, 22, lambda j, k: (math.sin(math.tau * k) * (1 - j) * 0.05 * edge(math.tau * k), 0.0006 + 0.0032 * step(0, 0.16, j) + 0.003 * step(0.4, 0.8, j), math.cos(math.tau * k) * (1 - j) * 0.046 * edge(math.tau * k)))
        rough_up(white, 0.0009, 0.012, i)
        tint(white, lambda p, n: mix("#fbf7ea", "#b9793a", 0.85 * step(0.86, 1.0, math.hypot(p.x / 0.05, p.z / 0.046) / edge(math.atan2(p.x, p.z)))), 0.3)
        yolk = ball([0.032, 0.02, 0.032], (0.003, 0.006, 0.002), 14, 8)
        tint(yolk, lambda p, n: mix("#f2a516", "#f8bc34", step(0, 0.8, n.y)), 0.12)
        for part in (white, yolk):
            place(part, (0.047 * (i * 2 - 1), 0, 0.012 * i))


# --- For the table

def _grape_bunch(at, turn, n=40, long=0.15, dark=True, seed=0):
    parts = []
    for k in range(n):
        t = (k + 0.5) / n
        far = 0.031 * math.sin(math.pi * min(1, 0.16 + t * 0.84)) ** 0.7
        a = k * 2.39996 + seed
        size = R(0.0215, 0.0245)
        it = ball([size, size * 1.1, size], (math.cos(a) * far, -0.012 - t * long * 0.85, math.sin(a) * far * 0.85), 7, 5)
        base = ("#2c1230", "#4b2348") if dark else ("#8f9e3c", "#c0c26a")
        tone = R(0, 1)
        tint(it, lambda p, n: mix(mix(*base, tone), "#8f86a4" if dark else "#e2dca4", 0.35 * step(0.3, 0.7, speck(p, 0.014, k))), 0.35)
        parts.append(it)
    parts.append(tint(tube([(0.004, 0.022, 0), (0, 0.012, 0.002), (0, 0.0, 0), (0, -long * 0.6, 0)], [0.0034, 0.0022, 0.002, 0.001], 5, steps=2), "#7a6236", 0.8))
    parts.append(tint(tube([(-0.014, 0.026, 0.003), (0.004, 0.022, 0), (0.02, 0.019, -0.003)], 0.0032, 5, steps=2), "#6a5230", 0.8))
    for part in parts:
        place(part, at, turn)


@food("Black grapes, hanging 0.15 from their stalk")
def grapes():
    _grape_bunch((0, 0, 0), (0, 0, 0))


def _orange(at, turn, size, i=0):
    it = ball([size, size * 0.95, size], (0, 0, 0), 14, 10, change=lambda w: 1 - 0.05 * step(0.93, 1, w.y))
    rough_up(it, 0.0007, 0.006, i)
    tint(it, lambda p, n: mix(mix("#d9720f", "#ee9428", speck(p, 0.02, i)), "#b4590c", 0.5 * step(0.6, 0.75, speck(p, 0.005, i + 2))), 0.42)
    button = tint(ball([0.008, 0.003, 0.008], (0, size * 0.445, 0), 6, 4), "#5d6a2c", 0.8)
    for part in (it, button):
        place(part, at, turn)


def _pear(at, turn, size, i=0):
    it = lathe([[0, 0.0], [0.2, 0.01], [0.38, 0.1], [0.46, 0.27], [0.43, 0.45], [0.3, 0.66], [0.2, 0.85], [0.17, 1.0], [0.1, 1.08], [0, 1.09]], sides=13, sharp=80)
    place(it, (0, 0, 0), (0, 0, 0), size)
    bend(it, lambda x, y, z: (x + 0.12 * (y / size) ** 2 * size * 0.6, y, z))
    tint(it, lambda p, n: mix(mix("#a9a13a", "#cdbb52", speck(p, 0.03, i)), "#a5572c", 0.75 * step(0.55, 0.75, speck((p.x, p.y * 0.5, p.z), 0.04, i + 4))), 0.5)
    stem = tint(tube([(0.07 * size, 1.05 * size, 0), (0.1 * size, 1.22 * size, 0), (0.17 * size, 1.36 * size, 0.01)], [0.0016, 0.0013, 0.0022], 4, steps=1), "#4e3820", 0.85)
    for part in (it, stem):
        place(part, at, turn)


@food("Fruit for a footed bowl 0.32 across: oranges, pears, apples and grapes over the edge")
def fruit():
    _orange((-0.075, 0.035, 0.045), (20, 30, 40), 0.078, 0)
    _orange((0.02, 0.035, -0.09), (-30, 80, 10), 0.076, 1)
    _orange((-0.005, 0.088, 0.01), (15, 0, -20), 0.078, 2)
    _apple((0.075, 0.036, 0.052), (20, 40, -15), 0.078, 0)
    _apple((-0.08, 0.036, -0.048), (-15, 90, 20), 0.076, 1)
    _apple((0.0, 0.034, 0.088), (35, 10, 5), 0.074, 2)
    _pear((0.085, 0.022, -0.045), (-12, 30, -38), 0.066, 0)
    _pear((-0.045, 0.075, -0.045), (-55, 40, 10), 0.062, 1)
    _grape_bunch((0.09, 0.085, 0.045), (35, 25, 62), 34, 0.13, True, 1)
    _grape_bunch((-0.03, 0.115, 0.065), (-62, -25, 0), 28, 0.11, False, 2)


@food("A cured leg cut open, lying along x with its knuckle at +x, 0.45 long")
def ham_cut():
    def spot(j, k):
        a, x = math.tau * k, -0.2 + j * 0.36
        r = 0.086 * (1 - step(0.25, 0.95, j) * 0.66) * (1 + 0.05 * math.sin(2 * a + 1))
        r *= 1 - 0.05 * step(0.75, 1, j) + 0.12 * step(0.9, 1, j)
        return (x, 0.078 - 0.02 * step(0.3, 1, j) + math.cos(a) * r * (0.9 if math.cos(a) > 0 else 0.86), math.sin(a) * r * 1.02)
    leg = skin(16, 18, spot)
    rough_up(leg, 0.003, 0.025)
    tint(leg, lambda p, n: mix(mix("#7a3d1c", "#b9713a", step(0.25, 0.75, speck(p, 0.03))), "#e0b780", 0.7 * step(0.5, 0.72, speck(p, 0.07, 3))), 0.45)
    bone = tint(tube([(0.13, 0.058, 0), (0.18, 0.058, 0), (0.215, 0.06, 0)], [0.017, 0.014, 0.018], 9, steps=2), mottled("#e4d6b6", "#bfa27a", 0.012), 0.6)
    tint(ball([0.03, 0.04, 0.044], (0.222, 0.06, 0), 9, 6), mottled("#ece0c4", "#c8ac84", 0.012), 0.6)
    def color(p, n):
        q = math.hypot((p.y - 0.078) / 0.0775, p.z / 0.088)
        c = mix("#a83a36", "#c25a50", speck(p, 0.022))
        c = mix(c, "#efd6c0", 0.85 * step(0.64, 0.72, speck((p.x, p.y, p.z * 0.6), 0.016, 2)) * step(0.2, 0.5, q))
        c = mix(c, "#f1e2c6", step(0.8, 0.88, q) * step(-0.05, 0.05, p.y - 0.06))
        c = mix(c, "#7c4120", step(0.95, 1.0, q))
        return mix(c, "#efe5cc", step(0.0175, 0.013, math.hypot(p.y - 0.066, p.z - 0.008)) if False else 1 - step(0.013, 0.0175, math.hypot(p.y - 0.066, p.z - 0.008)))
    face = skin(9, 24, lambda j, k: (-0.2005 - 0.002 * j, spot(0, k)[1] * (1 - j) + 0.07 * j, spot(0, k)[2] * (1 - j)))
    kit._outward(face)
    if sum(f.normal.x * f.area for f in face.data.polygons) > 0:
        face.data.flip_normals()
    tint(face, color, 0.35)
    for i in range(3): # Slices that have been cut
        def rim(q, y):
            return [(q * 0.062 * math.sin(math.tau * k / 20) * (1 + 0.06 * math.sin(math.tau * k / 10 + i)), y + 0.0015 * math.sin(math.tau * k / 20 * 3 + i), q * 0.074 * math.cos(math.tau * k / 20)) for k in range(20)]
        it = loft([rim(1, 0), rim(1, 0.002), rim(0.86, 0.0025), rim(0.55, 0.0028), rim(0.2, 0.0026)], smooth=70)
        tint(it, lambda p, n: mix(mix(mix("#b04440", "#c96a5e", speck(p, 0.02, i)), "#f0d8c2", 0.8 * step(0.62, 0.7, speck(p, 0.014, i + 2))), "#f1e2c6", step(0.86, 0.93, math.hypot(p.x / 0.062, p.z / 0.074))), 0.4)
        place(it, (-0.2 + 0.034 * i, 0.002 + 0.0035 * i, 0.135 + 0.004 * i), (0, 20 * i, -3 if i else 0))


@food("A salmon on its side, along x with its head at -x, 0.55 long")
def fish():
    long = 0.5
    def girth(j): # A blunt head, a deep shoulder and a narrow wrist before the tail.
        return (0.2 + 0.8 * step(-0.02, 0.36, j) ** 0.75) * (1 - 0.8 * step(0.42, 1.0, j)) * min(1, (j / 0.025 + 0.02)) ** 0.5
    def spot(j, k):
        a = math.tau * k
        up = 0.071 * girth(j) + 0.002
        return (-0.27 + j * long, 0.026 + math.sin(a) * up * 0.46, math.cos(a) * up * (1.04 if math.cos(a) > 0 else 0.94))
    body = skin(26, 16, spot)
    def color(p, n):
        j = (p.x + 0.27) / long
        back = p.z / max(0.071 * girth(j) + 0.002, 0.004) # 1 along the back
        c = mix("#e9e6dc", "#aab4b6", step(-0.5, 0.1, back))
        c = mix(c, "#4c5f68", step(0.15, 0.75, back + 0.15 * (speck(p, 0.02) - 0.5)))
        scale = 0.5 + 0.5 * math.sin(p.x * 900) * math.sin(p.z * 700)
        c = mix(c, "#f4f4ee", 0.16 * scale * step(0.22, 0.3, j))
        c = mix(c, "#22282c", 0.85 * step(0.69, 0.76, speck(p, 0.0085, 2)) * step(0.0, 0.3, back) * step(0.2, 0.26, j))
        gill = abs(j - 0.215 + 0.03 * back * back)
        c = mix(c, "#3c3436", 0.8 * (1 - step(0.004, 0.012, gill)))
        c = mix(c, "#5c4a48", 0.7 * (1 - step(0.004, 0.02, abs(back + 0.25 + (j - 0.05) * 2))) * (1 - step(0.07, 0.11, j)))
        return c
    tint(body, color, 0.25)
    eye = 0.115
    for size, out_, tone in ((0.015, 0.0, "#c9b46a"), (0.009, 0.0022, "#0c0c0e")):
        x, y, z = spot(eye, 0.19)
        tint(ball([size, size * 0.5, size], (x, y + out_, z), 9, 6, (25, 0, 0)), tone, 0.08)
    def fin(outline, at, turn, tone=("#5b686c", "#8a9290")):
        it = slab(outline, 0.0022, round=0)
        tint(it, lambda p, n: mix(*tone, 0.5 + 0.5 * math.sin(math.atan2(p.y, p.x + 0.001) * 40)), 0.4)
        place(it, at, turn)
    fin([(0, -0.012), (0.03, -0.034), (0.066, -0.056), (0.05, 0.0), (0.066, 0.056), (0.03, 0.034), (0, 0.012)], (0.218, 0.026, 0), (90, 0, 0))
    fin([(0, 0), (0.06, 0), (0.05, 0.018), (0.018, 0.036)], (-0.05, 0.026, 0.062), (90, 0, 0))
    fin([(0, 0), (0.018, 0), (0.024, 0.014)], (0.135, 0.026, 0.026), (90, 0, 0))
    fin([(0, 0), (0.035, 0), (0.034, -0.028)], (0.09, 0.026, -0.024), (90, 0, 0))
    fin([(0, 0), (0.026, 0), (0.034, -0.026)], (0.01, 0.026, -0.052), (90, 0, 0))
    fin([(0, 0.005), (0.05, -0.016), (0.046, 0.004), (0.03, 0.012)], (-0.155, 0.045, -0.012), (80, 0, 0), ("#7a8488", "#b4b8b2"))


def make(name):
    function, description = FOODS[name]
    start(sum(map(ord, name)))
    function()
    save("food_" + name, description, made_by="tools/assets/food_models.py")


if __name__ == "__main__":
    for name in sys.argv[1:] or FOODS:
        make(name)
