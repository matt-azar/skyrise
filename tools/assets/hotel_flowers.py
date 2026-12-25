#!/usr/bin/env python3
"""Shapes flowers and house plants without their pots: palms, aspidistra, roses, callas and kitchen herbs.
Leaves and petals are one sheet each, seen from both sides."""
from tint_kit import *

WANT = sys.argv[1:]
MADE = []


def want(name):
    if WANT and name not in WANT:
        return False
    MADE.append(name)
    start(len(name))
    return True


def finish(name, description, **more):
    save(name, description, **more)
    path = ROOT / "art/models" / name / f"{name}.gltf"
    model = json.loads(path.read_text())
    for surface in model["materials"]:
        surface["doubleSided"] = True
    path.write_text(json.dumps(model, separators=(",", ":")))


def along(root, way, size, turn_about=0.0):
    """A frame at `root` whose y runs `way`: gives a function from a leaf's own x, y, z to the room's."""
    up = Vector(way).normalized()
    side = up.cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 0.01 else Vector((1, 0, 0))
    side = Quaternion(up, turn_about) @ side
    face = side.cross(up)
    root = Vector(root)
    return lambda x, y, z: root + (side * x + up * y + face * z) * size


def blade(root, way, long, wide, bow=0.25, fold=0.25, turn=0.0, steps=4, widest=0.4, twist=0.0, droop=0.0, tip=0.04, across=2):
    """A leaf from `root`, folded along its middle and bowed back, bent down by `droop`."""
    frame = along(root, way, 1, turn)
    points, faces = [], []
    for j in range(steps + 1):
        v = j / steps
        w = wide / 2 * max(tip, (math.sin(math.pi * min(1, v ** (math.log(0.5) / math.log(widest)))) ** 0.8 if v < 1 else 0))
        if j == 0:
            w = wide * 0.06
        for i in range(across + 1):
            u = 2 * i / across - 1
            a = twist * v
            x, z = u * w * math.cos(a), u * w * math.sin(a) + abs(u) * w * fold * 2 - bow * long * v * v
            p = frame(x, long * v, -z)
            p.y -= droop * long * v * v
            points.append(p)
    n = across + 1
    for j in range(steps):
        for i in range(across):
            faces.append((j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i))
    return mesh(points, faces, "blade", 80)


def green(light, dark, root_y=0.0, grain=0.05, seed=0.0):
    return lambda p, n: mix(dark, light, 0.25 + 0.75 * speck(p, grain, seed))


# --- A kentia palm, its soil at y 0

if want("plant_kentia"):
    dice = random.Random(12)
    for f in range(9):
        a = f * 2.39996 + 0.3
        outer = f / 8
        tall, reach = 1.22 - 0.42 * outer + dice.uniform(-0.05, 0.05), 0.2 + 0.34 * outer
        out = Vector((math.sin(a), 0, math.cos(a)))
        base = out * (0.02 + 0.02 * outer)

        def spine(t, base=base, out=out, tall=tall, reach=reach, outer=outer):
            return base + out * reach * t ** 1.9 + Vector((0, tall * (t - (0.16 + 0.16 * outer) * t ** 4), 0))
        stalk = tube([spine(t / 7) for t in range(8)], [0.0085, 0.0075, 0.0065, 0.0055, 0.0045, 0.0035, 0.0025, 0.0015], 5, steps=1)
        tint(stalk, lambda p, n: mix("#5a6b34", "#3a6236", ease(0.1, 0.6, p.y)), 0.55)
        pairs = 13
        for k in range(pairs):
            t = 0.40 + 0.585 * (k / (pairs - 1)) ** 0.9
            here, ahead = spine(t), (spine(min(1, t + 0.02)) - spine(t - 0.02)).normalized()
            flat = ahead.cross(Vector((0, 1, 0))).normalized()
            long = (0.33 * math.sin(math.pi * (0.16 + 0.76 * k / (pairs - 1))) ** 0.7 + 0.03) * (0.85 + 0.15 * outer)
            for s in (1, -1):
                way = (flat * s * (1.0 - 0.45 * k / pairs) + ahead * (0.65 + 0.5 * k / pairs) + Vector((0, 0.1, 0))).normalized()
                leaf = blade(here, way, long * dice.uniform(0.92, 1.05), 0.03, bow=0.02, fold=0.16, turn=math.pi if s < 0 else 0, steps=3, widest=0.42, droop=dice.uniform(0.28, 0.46))
                tint(leaf, green("#4c7a40", "#28502c", grain=0.09, seed=f), 0.5)
        tint(blade(spine(0.985), (spine(1) - spine(0.95)).normalized(), 0.17, 0.028, steps=3, droop=0.3), green("#4c7a40", "#28502c"), 0.5)
    finish("plant_kentia", "Kentia palm without its pot", shade=0.5)

# --- Aspidistra for a planter 1.1 m long: see data for its size

if want("plant_aspidistra"):
    dice = random.Random(4)
    for i in range(42):
        x = (i + 0.5) / 42 - 0.5
        z = dice.uniform(-0.07, 0.07)
        lean = Vector((dice.uniform(-0.35, 0.35), 1, dice.uniform(-0.3, 0.3) + z * 3)).normalized()
        long = dice.uniform(0.34, 0.5)
        foot = Vector((x, 0, z))
        neck = foot + lean * 0.1
        stalk = tube([foot, neck], [0.004, 0.0035], 4, steps=1)
        tint(stalk, "#4a6a38", 0.6)
        tint(blade(neck, lean, long, dice.uniform(0.07, 0.095), bow=0.05, fold=0.14, turn=dice.uniform(0, 6.28), steps=5, widest=0.42, droop=dice.uniform(0.12, 0.4)), green("#477a3e", "#224a2a", grain=0.06, seed=i * 0.1), 0.42)
    finish("plant_aspidistra", "A meter of aspidistra leaves without the planter", shade=0.6)


# --- Cut flowers, standing in the mouth of a vase at y 0

def rose(at, way, size, color, inner, open_=1.0, seed=0):
    """A garden rose, `size` across."""
    dice = random.Random(seed)
    frame = along(at, way, size / 2, dice.uniform(0, 6))
    out = []
    for layer, (count, reach, high, lean, width) in enumerate(((3, 0.20, 0.92, 0.1, 1.5), (4, 0.42, 0.95, 0.42, 1.15), (5, 0.72, 0.8, 0.9, 1.0), (6, 0.98, 0.52, 1.25, 0.86))):
        reach *= 0.55 + 0.45 * open_ if layer > 1 else 1
        for i in range(count):
            a = math.tau * (i + 0.4 * layer) / count + dice.uniform(-0.12, 0.12)
            points, faces = [], []
            for j in range(4):
                v = j / 3
                r = 0.10 + (reach - 0.10) * (v ** (0.55 if layer < 3 else 0.8))
                h = high * v ** 1.15 - (0.10 * lean * v ** 5) + dice.uniform(-0.02, 0.02)
                half = width * (0.45 + 0.55 * math.sin(math.pi * min(1, 0.18 + v * 0.62)))
                for k in range(4):
                    u = 2 * k / 3 - 1
                    b = a + u * half * 0.62
                    edge = 1 - 0.16 * u * u * v
                    lip = r + 0.07 * lean * (v > 0.9) * (1 - u * u)
                    points.append(frame(lip * math.sin(b), h * edge, lip * math.cos(b)))
            for j in range(3):
                for k in range(3):
                    faces.append((j * 4 + k, j * 4 + k + 1, j * 4 + 5 + k, j * 4 + 4 + k))
            petal = mesh(points, faces, "petal", 80)
            shade = layer / 3
            tint(petal, mix(inner, color, 0.25 + 0.75 * shade), 0.62)
            out.append(petal)
    calyx = ball(size * 0.24, at, 6, 4)
    out.append(tint(calyx, "#4a6b34", 0.6))
    return out


def stem(points, radius=0.0025):
    return tint(tube(points, radius, 4, steps=2, caps=False), "#46662f", 0.6)


def leafy(points, dice, count, size, light="#4d7a3a", dark="#2a4f2a"):
    for i in range(count):
        t = dice.uniform(0.35, 0.85)
        i0 = min(len(points) - 2, int(t * (len(points) - 1)))
        here = Vector(points[i0]).lerp(Vector(points[i0 + 1]), t * (len(points) - 1) - i0)
        a = dice.uniform(0, math.tau)
        out = Vector((here.x, 0.0, here.z)).normalized() * 0.6 if Vector((here.x, 0, here.z)).length > 0.01 else Vector((0, 0, 0))
        way = Vector((math.sin(a), dice.uniform(0.1, 0.7), math.cos(a))) + out
        tint(blade(here, way, size * dice.uniform(0.8, 1.2), size * 0.52, bow=0.1, fold=0.2, turn=dice.uniform(-0.5, 0.5), steps=3, widest=0.45, droop=0.25), green(light, dark, grain=0.04, seed=i), 0.55)


def bunch(count, wide, low, high, sizes, colors, seed, leaves=2, leaf=0.075):
    dice = random.Random(seed)
    for i in range(count):
        a, r = i * 2.39996, math.sqrt((i + 0.4) / count)
        head = Vector((math.sin(a) * r * wide, low + (high - low) * (1 - r ** 1.7) + dice.uniform(-0.015, 0.015), math.cos(a) * r * wide))
        foot = Vector((math.sin(a), 0, math.cos(a))) * 0.02
        middle = foot.lerp(head, 0.55) - Vector((head.x, 0, head.z)) * 0.18
        path = [Vector((0, -0.05, 0)) + foot * 0.5, foot + Vector((0, 0.03, 0)), middle, head]
        stem(path)
        way = (Vector((head.x * 1.5, 0.12 + 0.1 * (1 - r), head.z * 1.5)) + Vector((dice.uniform(-0.05, 0.05), 0.05, dice.uniform(-0.05, 0.05))))
        color, inner = colors[i % len(colors)]
        rose(head, way, dice.uniform(*sizes), color, inner, dice.uniform(0.6, 1.0), seed * 50 + i)
        leafy(path[1:], dice, leaves, leaf)


RED = [("#a01c2c", "#6a0c18"), ("#7c1424", "#4a0812"), ("#d86a4c", "#b8432c"), ("#f0e2cc", "#e2c08c")]
CREAM = [("#f4eee0", "#ead2a0"), ("#efe2cc", "#e0be90"), ("#e8c8a8", "#d49a78")]
if want("flowers_roses"):
    bunch(17, 0.135, 0.15, 0.31, (0.075, 0.095), RED, 3)
    finish("flowers_roses", "Cut roses for a round vase", shade=0.6)
if want("flowers_roses_tall"):
    bunch(26, 0.23, 0.2, 0.55, (0.085, 0.11), CREAM, 5, leaves=2, leaf=0.1)
    finish("flowers_roses_tall", "A tall bunch of cream roses", shade=0.6)


def calla(at, way, size, turn, tired=False):
    """One wrapped white leaf around a yellow spike."""
    frame = along(at, way, size, turn)
    points, faces = [], []
    around, up = 11, 6
    for j in range(up + 1):
        v = j / up
        for i in range(around + 1):
            u = i / around * 2 - 1
            a = u * math.pi * 1.06
            front = 1 - abs(u) # 1 at the back, where it rises to a point.
            r = 0.05 + 0.10 * v + 0.26 * ease(0.45, 1.05, v) * (0.75 + 0.5 * front)
            h = 0.9 * v * (0.62 + 0.38 * front ** 0.8) + (0.10 * ease(0.75, 1, v) * ease(0.86, 1, front))
            if j == up:
                h -= 0.06 * (1 - front) + 0.04
            if tired:
                h -= 0.3 * ease(0.4, 1, v) * (1 - 0.5 * front)
                r *= 0.8 + 0.12 * math.sin(i * 2.4)
            points.append(frame(-r * math.sin(a) * (1 - 0.03 * u), h, -r * math.cos(a)))
    for j in range(up):
        for i in range(around):
            faces.append((j * (around + 1) + i, j * (around + 1) + i + 1, (j + 1) * (around + 1) + i + 1, (j + 1) * (around + 1) + i))
    cup = mesh(points, faces, "calla", 80)
    root = Vector(at)
    pale, deep = ("#cbb489", "#8f7a48") if tired else ("#f7f2e4", "#a9b670")
    tint(cup, lambda p, n: mix(deep, pale, ease(0.02, 0.42, (Vector(p) - root).length / size) if not tired else 0.3 + 0.7 * speck(p, 0.02)), 0.5)
    tint(tube([frame(0, 0.12, 0), frame(0, 0.35, 0.01), frame(0, 0.62, 0.03)], [0.028 * size, 0.04 * size, 0.018 * size], 6, steps=2), "#a8781c" if tired else "#e2ad2c", 0.75)


def callas(tired, bare=False):
    dice = random.Random(9)
    for i in range(7):
        a = i * 2.39996 + 0.4
        r = 0.03 + 0.11 * math.sqrt(i / 7)
        tall = (0.40 - 0.022 * i) * (0.86 if tired else 1)
        head = Vector((math.sin(a) * r * (1.5 if tired else 1), tall, math.cos(a) * r * (1.5 if tired else 1)))
        path = [Vector((0, -0.06, 0)), Vector((math.sin(a) * 0.015, 0.05, math.cos(a) * 0.015)), Vector((head.x * 0.45, tall * 0.62, head.z * 0.45)), head]
        if tired:
            path.insert(3, head + Vector((-head.x * 0.25, 0.045, -head.z * 0.25)))
        tint(tube(path, 0.0045, 6, steps=3), "#7a7a3c" if tired else "#5c8a3c", 0.45)
        if bare: # The flowers have dropped off.
            tint(ball(0.011, head, 6, 4), "#6c6a34", 0.7)
            continue
        way = Vector((head.x * 3.4, 0.3 if not tired else -0.12, head.z * 3.4))
        calla(head, way, dice.uniform(0.125, 0.145), dice.uniform(-0.4, 0.4), tired)
    for i in range(5):
        a = i * 1.257 + 0.9
        way = Vector((math.sin(a) * 0.62, 1, math.cos(a) * 0.62))
        foot = Vector((math.sin(a) * 0.012, -0.02, math.cos(a) * 0.012))
        tint(blade(foot, way, 0.33, 0.095, bow=0.05, fold=0.12, turn=dice.uniform(-0.4, 0.4), steps=5, widest=0.52, droop=0.75 if tired else 0.3),
             green("#7c7a3a", "#4c4a22") if tired else green("#417238", "#1f4526"), 0.45)


if want("flowers_calla"):
    callas(False)
    finish("flowers_calla", "Seven callas for a narrow vase", shade=0.55)
if want("flowers_calla_bare"):
    callas(True, True)
    finish("flowers_calla_bare", "The callas when their flowers have dropped", shade=0.55)
if want("flowers_calla_tired"):
    callas(True)
    finish("flowers_calla_tired", "The same callas a week too old", shade=0.55)

# --- Three kitchen herbs, 0.2 m apart, their soil at y 0

if want("plant_herbs"):
    dice = random.Random(2)
    for i in range(26): # Basil: broad cupped leaves in pairs.
        a, r = i * 2.39996, 0.052 * math.sqrt((i + 0.5) / 26)
        top = Vector((-0.2 + math.sin(a) * r * 1.25, 0.05 + 0.075 * (1 - (r / 0.052) ** 2) + dice.uniform(-0.01, 0.015), math.cos(a) * r * 1.25))
        if i % 2 == 0:
            tint(tube([[-0.2 + math.sin(a) * r * 0.6, 0, math.cos(a) * r * 0.6], top], 0.0014, 4, steps=1, caps=False), "#6f8f46", 0.6)
        for s in range(3):
            b = a + s * 2.1 + dice.uniform(-0.3, 0.3)
            tint(blade(top, [math.sin(b), 0.45, math.cos(b)], dice.uniform(0.026, 0.038), 0.023, bow=0.1, fold=-0.22, steps=3, widest=0.42, droop=0.35), green("#6f9c3c", "#3d6f28", grain=0.02, seed=i), 0.4)
    for i in range(20): # Rosemary: stiff needles up a stem.
        a, r = i * 2.39996, 0.045 * math.sqrt((i + 0.5) / 20)
        foot = Vector((math.sin(a) * r * 0.7, 0, math.cos(a) * r * 0.7))
        top = foot + Vector((math.sin(a) * r * 0.7, dice.uniform(0.1, 0.165), math.cos(a) * r * 0.7))
        tint(tube([foot, top], [0.0016, 0.0009], 4, steps=1, caps=False), "#6b5a3a", 0.8)
        for k in range(9):
            here = foot.lerp(top, 0.2 + 0.8 * k / 8)
            for s in (0, 1):
                b = k * 2.4 + s * math.pi
                needle = blade(here, [math.sin(b), 1.0, math.cos(b)], 0.02, 0.0032, bow=0, fold=0, steps=1, widest=0.4, tip=0.4, across=1)
                tint(needle, lambda p, n: mix("#4c6a4a", "#7f9a78", speck(p, 0.01)), 0.65)
    for i in range(34): # Parsley: three frilled lobes on each stem.
        a, r = i * 2.39996, 0.05 * math.sqrt((i + 0.5) / 34)
        foot = Vector((0.2 + math.sin(a) * r * 0.5, 0, math.cos(a) * r * 0.5))
        top = Vector((0.2 + math.sin(a) * r * 1.6, 0.06 + 0.06 * (1 - (r / 0.05) ** 2) + dice.uniform(-0.01, 0.02), math.cos(a) * r * 1.6))
        tint(tube([foot, top], 0.0011, 3, steps=1, caps=False), "#7aa04c", 0.6)
        for s in range(3):
            b = a + (s - 1) * 1.15
            points = [top]
            for k in range(7):
                c = b + (k - 3) * 0.24
                far = 0.022 * (1.0 if k % 2 else 0.62) * (1.12 if s == 1 else 0.9)
                points.append(top + Vector((math.sin(c) * far, 0.004 + 0.006 * (k % 2), math.cos(c) * far)))
            tint(mesh(points, [(0, k + 1, k + 2) for k in range(6)], "lobe", 80), lambda p, n: mix("#35702a", "#6aa53e", speck(p, 0.012, i)), 0.55)
    finish("plant_herbs", "Basil, rosemary and parsley without their pots", shade=0.6)
