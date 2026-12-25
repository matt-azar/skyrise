#!/usr/bin/env python3
"""Shapes desert plants: saguaros, a barrel cactus and an agave.

  tools/assets/desert_plants.py [NAME...]    Makes all of them, or some, as art/models/NAME/

All stand on y = 0 without a pot. The colors are in the points and there are no pictures.
"""
from food_models import *

PLANTS = {}


def plant(description):
    def keep(make):
        PLANTS[make.__name__] = (make, description)
        return make
    return keep


def column(path, radius, ribs=11, every=0.05, seed=0, green=("#23492c", "#4f8a50"), dome=1.0, dots="#d9d6ac"):
    """A ribbed stem along `path`, with a round top and pale tufts down every rib."""
    line = [Vector(p) for p in path]
    lengths = [0.0]
    for a, b in zip(line, line[1:]):
        lengths.append(lengths[-1] + (b - a).length)
    whole = lengths[-1]

    def along(s):
        s = max(0.0, min(whole, s))
        k = next(i for i in range(len(line) - 1) if s <= lengths[i + 1] + 1e-6)
        t = (s - lengths[k]) / max(lengths[k + 1] - lengths[k], 1e-6)
        return line[k].lerp(line[k + 1], t)
    rows = max(5, round_(whole / every))
    top = radius * dome
    stops = [whole * j / rows for j in range(rows) if whole * j / rows < whole - top * 1.05] + [whole - top + top * math.sin(q) for q in (0.0, 0.5, 0.9, 1.2, 1.45)]
    columns = ribs * 3
    points, faces, kinds = [], [], []
    side = Vector((1, 0, 0.001))
    for j, s in enumerate(stops):
        way = (along(min(s + 0.02, whole)) - along(max(s - 0.02, 0))).normalized()
        out = (side - way * side.dot(way)).normalized()
        side = out
        other = way.cross(out)
        into = max(0.0, (s - (whole - top)) / top)
        r = radius * math.sqrt(max(0.0, 1 - into * into)) * (0.86 + 0.14 * min(1, s / 0.12)) * (1 + 0.03 * math.sin(s * 9 + seed))
        for i in range(columns):
            crest = i % 3 == 0
            q = r * (1.0 if crest else 0.86)
            a = math.tau * i / columns
            points.append(tuple(along(s) + (out * math.cos(a) + other * math.sin(a)) * q))
            kinds.append((crest, j, i // 3, s / max(whole, 0.001)))
    for j in range(len(stops) - 1):
        for i in range(columns):
            n = (i + 1) % columns
            faces.append((j * columns + i, (j + 1) * columns + i, (j + 1) * columns + n, j * columns + n))
    points.append(tuple(along(whole)))
    kinds.append((True, 0, 0, 1.0))
    last = (len(stops) - 1) * columns
    faces += [(last + i, len(points) - 1, last + (i + 1) % columns) for i in range(columns)]
    it = mesh(points, faces, "stem", 80)
    kit._outward(it)
    shades = []
    for p, (crest, j, rib, s) in zip(points, kinds):
        c = mix(*green, (0.75 if crest else 0.1) + 0.3 * (speck(p, 0.12, seed) - 0.5))
        if crest and (j + rib) % 2 == 0:
            c = mix(c, dots, 0.8)
        shades.append(mix(c, "#7a6a48", 0.45 * (1 - step(0.0, 0.22, s)) if seed >= 0 else 0))
    left = iter(shades)
    return tint(it, lambda p, n: next(left), 0.75)


def flower(at, size, color, turn=(0, 0, 0), middle="#e8c440"):
    for ring, count, lift in ((1.0, 7, 0.4),):
        for i in range(count):
            leaf_ = leaf(size * 0.62 * ring, size * 0.34, (0, 0, 0), (0, 0, 0), curl=lift, cup=0.3, rows=2, thick=0.0006)
            tint(leaf_, lambda p, n: mix(color, "#fff6e0", 0.35 * step(0.0, size * 0.25, p.length)), 0.6)
            place(place(leaf_, turn=(28 if ring < 1 else 8, 360 * (i + ring) / count, 0)), at, turn)
    tint(ball(size * 0.24, (at[0], at[1] + size * 0.08, at[2]), 7, 5), middle, 0.8)


def arm(at, side, reach, up, r, seed=0, lean=0.0):
    c = math.cos(lean), math.sin(lean)
    path = [(0, 0), (0.55, 0.01), (0.86, 0.09), (0.98, 0.28), (1.0, 0.5)]
    points = [(side * reach * q * c[0], at + reach * h, side * reach * q * c[1]) for q, h in path] + [(side * reach * c[0], at + reach * 0.5 + up, side * reach * c[1])]
    column(points, r, 9, 0.045, seed)
    return points[-1]


@plant("A saguaro with two arms and cream flowers, 1.75 m tall")
def saguaro_tall():
    column([(0, 0, 0), (0.01, 0.9, 0), (0, 1.75, 0)], 0.118, 13, 0.055, 1)
    for tip, n in ((arm(0.92, 1, 0.3, 0.55, 0.076, 2, 0.15), 3), (arm(1.12, -1, 0.3, 0.42, 0.073, 3, 0.2), 3), ((0, 1.75, 0), 4)):
        for k in range(n):
            a = k * math.tau / n + tip[0] * 9
            flower((tip[0] + 0.045 * math.cos(a), tip[1] - 0.012, tip[2] + 0.045 * math.sin(a)), 0.085, "#f3e6c8", (22 * math.sin(a), 0, -22 * math.cos(a)))


@plant("A saguaro with one arm and pink flowers, 0.8 m tall")
def saguaro_small():
    column([(0, 0, 0), (0, 0.4, 0), (0.005, 0.8, 0)], 0.112, 12, 0.05, 4)
    for tip, n in ((arm(0.34, 1, 0.24, 0.2, 0.064, 5, -0.2), 2), ((0, 0.8, 0), 4)):
        for k in range(n):
            a = k * math.tau / n + 0.5
            flower((tip[0] + 0.042 * math.cos(a), tip[1] - 0.012, tip[2] + 0.042 * math.sin(a)), 0.08, "#e0567a", (22 * math.sin(a), 0, -22 * math.cos(a)))


@plant("A saguaro with two arms and one coral flower, 1.12 m tall")
def saguaro():
    column([(0, 0, 0), (0.008, 0.6, 0), (0, 1.12, 0)], 0.09, 11, 0.05, 6)
    arm(0.42, 1, 0.235, 0.3, 0.052, 7, 0.1)
    arm(0.24, -1, 0.215, 0.26, 0.048, 8, 0.15)
    flower((0, 1.112, 0), 0.09, "#ff8f78")


@plant("A young saguaro without arms, 0.5 m tall")
def saguaro_column():
    column([(0, 0, 0), (0.004, 0.25, 0), (0, 0.5, 0)], 0.085, 10, 0.045, 9)


@plant("A barrel cactus with a pink flower, 0.26 across")
def barrel_cactus():
    column([(0, -0.02, 0), (0, 0.1, 0), (0, 0.22, 0)], 0.128, 14, 0.03, -1, ("#2f5a2c", "#6f9a4c"), 1.15, "#e8c878")
    flower((0, 0.216, 0), 0.07, "#e8567a")


@plant("An agave, 0.42 across")
def agave():
    for ring, count, long, tip, base in ((0, 9, 0.215, 16, 0.02), (1, 8, 0.2, 36, 0.024), (2, 6, 0.165, 58, 0.03), (3, 4, 0.12, 76, 0.034)):
        for i in range(count):
            it = leaf(long, 0.058 - 0.006 * ring, (0, 0, 0), (0, 0, 0), curl=0.16, cup=0.62, rows=4, thick=0.004)
            tint(it, lambda p, n: mix(mix("#5f8f78", "#9cc0a4", step(0.1, 0.9, -p.z / long)), "#5a3420", step(0.93, 1.0, -p.z / long)), 0.6)
            place(it, (0, base, 0), (tip, 360 * (i + 0.5 * ring) / count + 17 * ring, 0))



@plant("A tumbleweed, 0.45 across")
def tumbleweed():
    turn_by = lambda v, way, by: Quaternion(way, by) @ v

    def branch(at, way, long, thick, depth, color):
        axis = way.orthogonal().normalized()
        axis = turn_by(axis, way, R(0, math.tau))
        path = [at]
        for _ in range(4):
            way = turn_by(way, axis, 0.27) # Every twig curls in toward the ball.
            path.append(path[-1] + way * long / 4)
        path = [p if p.length < 0.225 else p.normalized() * 0.225 for p in path]
        tint(tube([tuple(p) for p in path], [thick * (1 - 0.18 * i) for i in range(5)], 3, steps=1, caps=False), color, 0.95)
        if depth:
            for i, k in enumerate((1, 2, 3, 4)[-3 if depth > 1 else -2:]):
                out = turn_by(way, axis.cross(way).normalized(), (0.85 if i % 2 else -0.85) + R(-0.2, 0.2))
                branch(path[k], turn_by(out, path[k].normalized() if path[k].length > 0.01 else axis, R(-0.5, 0.5)), long * 0.66, thick * 0.62, depth - 1, color)
    for i in range(13):
        up = 1 - 2 * (i + 0.5) / 13
        a = 2.39996 * i
        way = Vector((math.sqrt(1 - up * up) * math.cos(a), up, math.sqrt(1 - up * up) * math.sin(a)))
        branch(way * 0.01, way, 0.2, 0.0042, 2, mix("#7d6440", "#a88d5e", R(0, 1)))
    for thing in list(bpy.context.scene.objects):
        if thing.type == "MESH":
            place(thing, (0, 0.215, 0))



@plant("A clump of snake plant, 0.55 m tall")
def snake_plant():
    for i, x, z, d in scatter(13, 0.1, 3):
        tall, wide, lean, spin = R(0.4, 0.55) * (1 - 0.35 * d), R(0.042, 0.056), 5 + 17 * d, math.degrees(math.atan2(x, z)) + R(-25, 25)
        twist, seed = R(-0.7, 0.7), R(0, 9)

        def blade(j, i):
            w = wide / 2 * (0.62 + 0.38 * math.sin(math.pi * min(1, j * 1.25))) * (1 if j < 0.7 else math.sqrt(max(0.0, 1 - ((j - 0.7) / 0.3) ** 2)))
            q = (i - 0.5) * 2
            a = twist * j
            y = 0.35 * w * q * q
            return (w * q * math.cos(a) + y * math.sin(a), tall * j, y * math.cos(a) - w * q * math.sin(a) + 0.05 * j * j)
        it = skin(9, 4, blade, False)
        solid = it.modifiers.new("thick", "SOLIDIFY")
        solid.thickness = 0.004
        kit.apply(it)

        def color(p, n):
            edge = abs(p.x * math.cos(twist * p.y / tall) - p.z * math.sin(twist * p.y / tall)) / (wide / 2)
            band = 0.5 + 0.5 * math.sin(p.y * 130 + seed + 3 * speck(p, 0.02, seed))
            return mix(mix("#28502f", "#7fa07a", 0.75 * band), "#d9c75e", step(0.72, 0.95, edge))
        tint(it, color, 0.45)
        place(it, (x, 0, z), (lean, spin, 0))


if __name__ == "__main__":
    for name in sys.argv[1:] or PLANTS:
        function, about = PLANTS[name]
        start(sum(map(ord, name)))
        function()
        save(name, about, made_by="tools/assets/desert_plants.py")
