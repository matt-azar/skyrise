"""Sculpts the moon base's airlock: its two hatches, and what lines the chamber between them.

  python3 tools/moon/models/airlock.py

The chamber's origin is the middle of its floor, with the way out at +z. A hatch's origin is the middle
of its foot. game/props/moon/airlock.gd moves the hatches, their wheels and bars.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from shell import *

WIDE, DEEP, TALL = 1.55, 1.60, 2.60 # Half the chamber's width and length, and its height
WALL = 0.30
OPEN = (1.2, 2.2, 0.20) # The ways through: width, height, corners
LEAF = (1.36, 2.30, 0.26) # The hatches, which overlap them
PORT = 1.56 # As in airlock.gd
WHEEL = 1.02
CLOTH = "moon_canvas #d6d2c4"
BLACK = "moon_enamel #1b1d1e"
SPRING_LOW, BEND = 2.12, 0.48 # The chamber's own corner under the ceiling


def dusty(things, top=0.7, much=0.65):
    """Gray dust that the boots brought in, thick at the foot."""
    for thing in things:
        if "Color" not in thing.data.color_attributes:
            continue
        def on(at, color):
            low = max(0.0, 1 - at.y / top)
            t = min(1.0, low ** 1.6 * much * (0.75 + 0.6 * noise.noise(at * 6)) + 0.03)
            return tuple(c * (1 - t) + g * t for c, g in zip(color, (0.24, 0.225, 0.205)))
        tint(thing, on)
    return things


def stripes(w, h, z, y, turn=(0, 0, 0), x=0, lying=False, count=None):
    """Slanting bars of orange on black, w wide and h high."""
    made = [box((w, h, 0.004), (x, y, z), BLACK, 0, turn) if not lying else box((w, 0.004, h), (x, y, z), BLACK, 0)]
    n = count or round(w / (h * 1.1))
    step = w / n
    for i in range(n):
        x0 = -w / 2 + step * i
        lean = min(h, step) * 0.5
        shape = [(x0 + lean * 0.0, -h / 2), (x0 + step * 0.5, -h / 2), (x0 + step * 0.5 + lean, h / 2), (x0 + lean, h / 2)]
        if lying:
            made.append(mesh([(x + px, y + 0.0046, z - py) for px, py in shape], [(0, 1, 2, 3)], ORANGE))
        else:
            spin = 1 if turn[1] == 0 else -1
            made.append(mesh([(x + spin * px, y + h / 2 + py, z + spin * 0.0026) for px, py in shape], [(0, 1, 2, 3)], ORANGE))
    return made


def hatch():
    start()
    w, h, r = LEAF
    hole = circle(0.165, 0, PORT, 36)
    leaf = [cut_out(rounded(w, h, r, 0, h / 2 + 0.012), 0.056, WHITE, (0, 0, 0), r=0.012, holes=[hole])]
    leaf.append(cut_out(rounded(w - 0.17, h - 0.17, r - 0.05, 0, h / 2 + 0.012), 0.086, WHITE, (0, 0, 0), r=0.024, holes=[hole]))
    for s in (-1, 1):
        turn = (0, 0 if s > 0 else 180, 0)
        spin = lambda x, y, z: (x * s, y, z * s)
        f = 0.043 # The raised field
        # The porthole: a thick bolted ring, a gasket and a deep sleeve
        leaf.append(lathe([(0.160, -0.045), (0.160, 0.020), (0.166, 0.026), (0.182, 0.026), (0.188, 0.020), (0.236, 0.020), (0.245, 0.014), (0.250, 0.0)], ALUMINUM, spin(0, PORT, f - 0.002), (90, turn[1], 0), sides=44))
        leaf.append(lathe([(0.166, -0.03), (0.150, -0.03), (0.146, -0.024), (0.146, -0.012), (0.150, -0.006), (0.166, -0.006)], RUBBER, spin(0, PORT, f - 0.002), (90, turn[1], 0), sides=40))
        leaf += [bolt(spin(0.213 * math.cos(a), PORT + 0.213 * math.sin(a), f + 0.018), (90, turn[1], 0), 0.012) for a in (math.tau * i / 12 for i in range(12))]
        # Pressed stiffeners
        def bar(x0, y0, x1, y1, wide=0.05):
            long = math.hypot(x1 - x0, y1 - y0)
            a = math.degrees(math.atan2(y1 - y0, x1 - x0))
            return cut_out(rounded(long, wide, wide * 0.48, steps=5), 0.030, WHITE, spin((x0 + x1) / 2, (y0 + y1) / 2, f + 0.004), (0, turn[1], a), r=0.012)
        leaf += [bar(-0.50, y, 0.50, y) for y in (0.36, 0.64)] + [bar(-0.50, 1.27, -0.20, 1.27), bar(0.20, 1.27, 0.50, 1.27)]
        leaf += [bar(sx * 0.50, 0.30, sx * 0.50, 0.90, 0.045) for sx in (-1, 1)] + [bar(sx * 0.50, 1.16, sx * 0.50, 1.88, 0.045) for sx in (-1, 1)]
        leaf.append(cut_out(rounded(1.06, 0.165, 0.03, 0, 2.05), 0.008, ORANGE, spin(0, 0, f + 0.003), turn, r=0.003)) # The words go on this.
        leaf += [bolt(spin(sx * 0.505, 2.05 + sy * 0.057, f + 0.007), (90, turn[1], 0), 0.006) for sx in (-1, 1) for sy in (-1, 1)]
        leaf += stripes(0.96, 0.085, s * (f + 0.0015), 0.135, turn)
        # Bolts round the flange, and the cams the bars push against
        ring = rounded(w - 0.085, h - 0.085, r - 0.03, 0, h / 2 + 0.012, steps=3)
        whole = sum(math.dist(p, q) for p, q in zip(ring, ring[1:] + ring[:1]))
        count = 34
        for i in range(count):
            left = whole * (i + 0.5) / count
            for p, q in zip(ring, ring[1:] + ring[:1]):
                step = math.dist(p, q)
                if left <= step:
                    leaf.append(bolt(spin(p[0] + (q[0] - p[0]) * left / step, p[1] + (q[1] - p[1]) * left / step, 0.027), (90, turn[1], 0), 0.010))
                    break
                left -= step
        # The gearbox behind the wheel, guides for the bars and two grips
        leaf.append(lathe([(0.115, 0), (0.115, 0.012), (0.105, 0.022), (0.060, 0.026), (0.040, 0.034), (0.030, 0.050), (0, 0.050)], STEEL, spin(0, WHEEL, f), (90, turn[1], 0), sides=32))
        leaf += [bolt(spin(0.090 * math.cos(a), WHEEL + 0.090 * math.sin(a), f + 0.016), (90, turn[1], 0), 0.008) for a in (math.tau * i / 6 for i in range(6))]
        for x in (-0.44, -0.24, 0.24, 0.44):
            leaf.append(box((0.045, 0.060, 0.034), spin(x, WHEEL - 0.030, f + 0.014), STEEL, 0.008, turn))
        for y in (0.22, 0.50, 0.76):
            leaf.append(box((0.060, 0.040, 0.034), spin(0, y - 0.02, f + 0.014), STEEL, 0.008, turn))
        for sx in (-1, 1):
            x = sx * 0.38
            leaf.append(tube([spin(x, 1.40, f), spin(x, 1.40, f + 0.05), spin(x, 1.72, f + 0.05), spin(x, 1.72, f)], 0.0125, ORANGE, sides=12, smooth=5))
            leaf += [lathe([(0.026, 0), (0.026, 0.006), (0.016, 0.010), (0.0, 0.010)], STEEL, spin(x, y, f), (90, turn[1], 0), sides=16) for y in (1.40, 1.72)]
    # Carriages that hang the leaf on its rail
    for x in (-0.42, 0.42):
        leaf += [box((0.17, 0.10, 0.030), (x, h - 0.055, -0.012), STEEL, 0.008), *[lathe([(0, -0.012), (0.030, -0.012), (0.034, -0.008), (0.026, 0), (0.034, 0.008), (0.030, 0.012), (0, 0.012)], ALUMINUM, (x + dx, h + 0.045, 0), (90, 0, 0), sides=20) for dx in (-0.05, 0.05)]]
    wheel, sides_bar, foot_bar = [], [], []
    ring = [(0.170 + 0.0165 * math.cos(a), 0.0165 * math.sin(a)) for a in (math.tau * i / 12 for i in range(13))]
    wheel.append(lathe(ring, ORANGE, (0, 0, 0), (90, 0, 0), sides=40))
    for i in range(3): # Spokes that dish toward the hub
        a = math.tau * i / 3 + math.pi / 2
        wheel.append(tube([(0.165 * math.cos(a), 0.165 * math.sin(a), 0), (0.09 * math.cos(a), 0.09 * math.sin(a), -0.012), (0.02 * math.cos(a), 0.02 * math.sin(a), -0.016)], 0.0115, ORANGE, sides=10, smooth=3))
    wheel.append(lathe([(0, 0.012), (0.018, 0.012), (0.034, 0.004), (0.036, -0.012), (0.030, -0.034), (0, -0.034)], STEEL, (0, 0, 0), (90, 0, 0), sides=24))
    sides_bar += [box((0.52, 0.030, 0.016), (0.11 + 0.26, -0.015, 0), ALUMINUM, 0.004), lathe([(0, 0), (0.015, 0), (0.015, 0.045), (0.009, 0.055), (0, 0.055)], STEEL, (0.625, 0, 0), (0, 0, -90), sides=14)]
    foot_bar += [box((0.030, 0.72, 0.016), (0, -0.11 - 0.72, 0), ALUMINUM, 0.004), lathe([(0, 0), (0.015, 0), (0.015, 0.045), (0.009, 0.055), (0, 0.055)], STEEL, (0, -0.825, 0), (180, 0, 0), sides=14)]
    glass = [lathe([(0, 0), (0.158, 0), (0.158, 0.028), (0, 0.028)], "#d7e2da r0.04 a0.16", (0, PORT, -0.014), (90, 0, 0), sides=32)]
    shade(leaf, 0.05, 0.45, 12)
    dusty(leaf, 0.9, 0.5)
    export(f"{MODELS}hatch.glb", {"leaf": leaf, "wheel": wheel, "bar": sides_bar, "foot": foot_bar, "glass": glass})


def section(inset=0.0):
    """The chamber's outline on the east side, from the rail up over the corner to the middle of the ceiling: x, y and the way in."""
    out = [(WIDE - inset, 1.06, -1, 0), (WIDE - inset, SPRING_LOW, -1, 0)]
    for i in range(1, 9):
        t = math.pi / 2 * i / 8
        out.append((WIDE - BEND + (BEND - inset) * math.cos(t), SPRING_LOW + (BEND - inset) * math.sin(t), -math.cos(t), -math.sin(t)))
    return out + [(0.52, TALL - inset, 0, -1)]


def quilt(z0, z1, east, cell=0.235):
    """A stitched blanket over the wall and the corner, puffed between its seams."""
    path = section(0.004)
    far = [0.0]
    for p, q in zip(path, path[1:]):
        far.append(far[-1] + math.dist(p[:2], q[:2]))
    def at(s):
        for i in range(len(path) - 1):
            if s <= far[i + 1] + 1e-9:
                t = (s - far[i]) / (far[i + 1] - far[i])
                return [path[i][k] + (path[i + 1][k] - path[i][k]) * t for k in range(4)]
        return list(path[-1])
    rows, columns = max(1, round(far[-1] / cell)), max(1, round((z1 - z0) / cell))
    fine = 6
    m, n = rows * fine, columns * fine
    points, faces, hand = [], [], 1 if east else -1
    for i in range(m + 1):
        x, y, nx, ny = at(far[-1] * i / m)
        for k in range(n + 1):
            a, c = abs(math.sin(math.pi * i / fine)), abs(math.sin(math.pi * k / fine))
            puff = 0.030 * (a * c) ** 0.55 + 0.004
            edge = i in (0, m) or k in (0, n)
            puff = 0.0 if edge else puff
            z = z0 + (z1 - z0) * k / n
            puff += 0.0 if edge else 0.004 * noise.noise(Vector((x * 9, y * 9, z * 9)))
            points.append((hand * (x + nx * puff), y + ny * puff, z))
    for i in range(m):
        for k in range(n):
            f = (i * (n + 1) + k, i * (n + 1) + k + 1, (i + 1) * (n + 1) + k + 1, (i + 1) * (n + 1) + k)
            faces.append(f if east else f[::-1])
    made = mesh(points, faces, CLOTH, 80)
    mesh_data, layer = made.data, made.data.color_attributes["Color"]
    for corner in mesh_data.loops:
        i, k = divmod(corner.vertex_index, n + 1)
        deep = min(abs(math.sin(math.pi * i / fine)), abs(math.sin(math.pi * k / fine)))
        tone = 0.55 + 0.45 * min(1.0, deep * 1.8)
        c = layer.data[corner.index].color
        layer.data[corner.index].color = (c[0] * tone, c[1] * tone, c[2] * tone, 1)
    return made


def rib(z, wide=0.085, deep=0.075):
    """A frame of the pressure vessel, standing out from the wall."""
    def line(inset):
        half = [(WIDE - inset, 0.0)] + [(x, y) for x, y, *_ in section(inset)[1:-1]]
        return half + [(-x, y) for x, y in reversed(half)]
    made = [cut_out(line(-0.02) + line(deep)[::-1], wide * 0.45, WHITE, (0, 0, z), r=0.006), cut_out(line(deep - 0.022) + line(deep + 0.006)[::-1], wide, WHITE, (0, 0, z), r=0.007)]
    for s in (-1, 1):
        for y in (0.35, 0.75, 1.25, 1.70):
            made += [lathe([(0.030, 0), (0.030, 0.006), (0.020, 0.007), (0.019, 0)], ALUMINUM, (s * (WIDE - 0.034), y, z + d * wide * 0.23), (90 if d > 0 else -90, 0, 0), sides=18) for d in (-1, 1)]
    return made


def way_through(z, out):
    """Round one of the hatchways: the sleeve in the wall, the seat of the gasket and the ring outside. `out` is +1 at the way to the Moon."""
    w, h, r = OPEN
    made = []
    middle = z + out * WALL / 2
    square = [(w / 2 + 0.01, -0.001), (w / 2 + 0.01, h + 0.01), (-w / 2 - 0.01, h + 0.01), (-w / 2 - 0.01, -0.001)]
    made.append(cut_out(square + arch(w - 0.03, h - 0.015, r)[::-1], WALL + 0.012, STEEL, (0, 0, middle)))
    # Inside: a flat seat, with the gasket the hatch presses on
    made.append(cut_out(arch(w + 0.30, h + 0.135, r + 0.13) + arch(w - 0.03, h - 0.015, r)[::-1], 0.020, STEEL, (0, 0, z - out * 0.008), r=0.004))
    made.append(cut_out(arch(w + 0.095, h + 0.045, r + 0.05) + arch(w + 0.035, h + 0.015, r + 0.02)[::-1], 0.030, RUBBER, (0, 0, z - out * 0.014), r=0.010))
    # Outside: a heavy ring with bolts and an orange lip
    face = z + out * WALL
    turn = (0, 0 if out > 0 else 180, 0)
    made.append(cut_out(arch(w + 0.34, h + 0.17, r + 0.15) + arch(w - 0.03, h - 0.015, r)[::-1], 0.036, WHITE, (0, 0, face + out * 0.016), r=0.010))
    made.append(cut_out(arch(w + 0.10, h + 0.05, r + 0.05) + arch(w - 0.034, h - 0.017, r)[::-1], 0.066, ORANGE, (0, 0, face + out * 0.018), r=0.013))
    line = arch(w + 0.225, h + 0.1125, r + 0.10, 4)
    whole = sum(math.dist(p, q) for p, q in zip(line, line[1:]))
    for i in range(30):
        left = whole * (i + 0.5) / 30
        for p, q in zip(line, line[1:]):
            step = math.dist(p, q)
            if left <= step:
                made.append(bolt((p[0] + (q[0] - p[0]) * left / step, p[1] + (q[1] - p[1]) * left / step, face + out * 0.032), (90, turn[1], 0), 0.0125))
                break
            left -= step
    made.append(box((w - 0.03, 0.010, WALL + 0.10), (0, 0, middle), STEEL, 0.004, steps=1))
    made += stripes(w - 0.06, 0.12, z + out * 0.10, 0.0105, lying=True)
    # The rail the hatch hangs on, its brackets, and the guide in the floor
    zr = z - out * 0.10
    made.append(cut_out([(-0.72, -0.014), (WIDE, -0.014), (WIDE, 0.014), (-0.72, 0.014)], 0.022, ALUMINUM, (0, LEAF[1] + 0.045, zr), r=0.004))
    made += [box((0.05, 0.055, 0.10), (x, LEAF[1] + 0.045, z - out * 0.055), STEEL, 0.008) for x in (-0.68, -0.1, 0.62, 1.30)]
    made.append(box((WIDE + 0.70, 0.008, 0.018), ((WIDE - 0.70) / 2, 0.006, zr), STEEL, 0.002, steps=1))
    # The slot in the east wall that takes the hatch
    slot = [(z - out * 0.19), (z - out * 0.015)]
    lo, hi = min(slot), max(slot)
    made.append(box((0.012, 2.34, hi - lo), (WIDE - 0.002, 0.01, (lo + hi) / 2), "moon_vinyl #070808", 0))
    made += [box((0.030, 2.37, 0.020), (WIDE - 0.012, 0, e), ALUMINUM, 0.006, steps=1) for e in (lo - 0.008,)] + [box((0.030, 0.020, hi - lo), (WIDE - 0.012, 2.35, (lo + hi) / 2), ALUMINUM, 0.006, steps=1)]
    # The sign over it
    made.append(box((0.46, 0.13, 0.05), (0, 2.42, z - out * 0.03), DARK, 0.014))
    made.append(cut_out(rounded(0.42, 0.095, 0.015), 0.006, BLACK, (0, 2.485, z - out * 0.056), turn, r=0.002))
    return made


def desk():
    """The gauge and the lever on the east wall. Faces +z from its own middle, as in airlock.gd."""
    things = [box((0.58, 0.76, 0.115), (0, 0.98, -0.010), WHITE, 0.030, steps=3), cut_out(rounded(0.50, 0.68, 0.022, 0, 1.36), 0.010, SAGE, (0, 0, 0.048), r=0.003)]
    things += [bolt((sx * 0.225, 1.36 + sy * 0.315, 0.053), (90, 0, 0), 0.007) for sx in (-1, 1) for sy in (-1, 0, 1)]
    things.append(lathe([(0, 0), (0.150, 0), (0.150, 0.004), (0, 0.004)], "moon_enamel #f2f0e4", (-0.08, 1.55, 0.054), (90, 0, 0), sides=40))
    things.append(lathe([(0.148, 0.004), (0.148, 0.020), (0.154, 0.028), (0.166, 0.028), (0.174, 0.018), (0.176, 0.0)], ALUMINUM, (-0.08, 1.55, 0.050), (90, 0, 0), sides=40))
    things += [bolt((-0.08 + 0.1655 * math.cos(a), 1.55 + 0.1655 * math.sin(a), 0.076), (90, 0, 0), 0.005) for a in (math.pi / 4 + math.pi / 2 * i for i in range(4))]
    things.append(cut_out(rounded(0.085, 0.40, 0.030, 0.18, 1.42), 0.012, STEEL, (0, 0, 0.056), r=0.004, holes=[rounded(0.036, 0.33, 0.016, 0.18, 1.42)]))
    things.append(box((0.040, 0.335, 0.004), (0.18, 1.2525, 0.051), "moon_vinyl #070808", 0))
    # Pipes to the gauge from the ceiling, a regulator and a loop of hose
    things += [tube([(-0.08, 1.72, 0.0), (-0.08, 1.95, 0.0), (-0.08, 2.10, 0.02), (-0.08, 2.26, 0.09), (-0.08, 2.40, 0.22)], 0.012, BRASS, sides=10, smooth=4), tube([(0.18, 1.72, 0.0), (0.18, 2.0, 0.0), (0.18, 2.14, 0.03), (0.18, 2.36, 0.17)], 0.016, SAGE, sides=12, smooth=4)]
    things += [lathe([(0, -0.03), (0.022, -0.03), (0.022, 0.03), (0, 0.03)], BRASS, (-0.08, 1.80, 0), sides=6), lathe([(0, -0.03), (0.027, -0.03), (0.027, 0.03), (0, 0.03)], STEEL, (0.18, 1.80, 0), sides=6)]
    return things


def chamber():
    start()
    things = []
    for z in (-1.03, 1.03):
        things += rib(z)
    cloth = [quilt(z0, z1, east) for east in (False, True) for z0, z1 in ((-0.985, 0.985),)] + [quilt(s * 1.075 if s > 0 else -1.40, 1.40 if s > 0 else -1.075, east) for s in (-1, 1) for east in (False, True)]
    for s in (-1, 1): # Below: ribbed sheet, a rail over it and a gutter
        wave = [(WIDE - 0.002 - 0.012 * max(0.0, math.sin(math.tau * (y - 0.14) / 0.12)) ** 0.6, y) for y in (0.14 + 0.012 * i for i in range(71))]
        profile = [(WIDE - x, y) for x, y in wave]
        for z0, z1 in ((-1.41, -1.075), (-0.985, 0.985), (1.075, 1.41)):
            things.append(run(profile, (s * WIDE, z0), (s * WIDE, z1), (-s, 0), SAGE, 60))
            things.append(run([(0, 0.998), (0.024, 1.000), (0.034, 1.010), (0.034, 1.050), (0.024, 1.062), (0, 1.064)], (s * WIDE, z0), (s * WIDE, z1), (-s, 0), ALUMINUM, 50))
            things.append(run([(0.0, 0), (0.05, 0), (0.05, 0.03), (0.022, 0.05), (0.022, 0.14), (0, 0.145)], (s * WIDE, z0), (s * WIDE, z1), (-s, 0), STEEL, 40))
        # Ropes of a rail to hold on to, west; pipes, both
        for y, r, c in (((2.30, 0.017, STEEL),) if s > 0 else ()):
            pass
    things.append(tube([(-WIDE + 0.03, 0.92, -0.90), (-WIDE + 0.10, 0.92, -0.86), (-WIDE + 0.10, 0.92, 0.86), (-WIDE + 0.03, 0.92, 0.90)], 0.019, ORANGE, sides=14, smooth=5))
    things += [tube([(-WIDE + 0.10, 0.905, z), (-WIDE + 0.07, 0.86, z), (-WIDE + 0.01, 0.86, z)], 0.009, STEEL, sides=8, smooth=3) for z in (-0.55, 0, 0.55)]
    # The lockers for gloves
    for z in (-0.5, 0.5):
        things += [box((0.075, 0.37, 0.33), (-WIDE + 0.012, 1.235, z), WHITE, 0.018), cut_out(rounded(0.29, 0.33, 0.022, 0, 1.42), 0.014, SAGE, (-WIDE + 0.050, 0, z), (0, 90, 0), r=0.005),
                   box((0.018, 0.016, 0.085), (-WIDE + 0.066, 1.355, z), ORANGE, 0.005), *[lathe([(0, -0.03), (0.007, -0.03), (0.007, 0.03), (0, 0.03)], STEEL, (-WIDE + 0.052, y, z - 0.155), sides=10) for y in (1.32, 1.52)]]
    # Overhead: a tray for the lamp, and pipes from the station to the outer hatch
    for x, r, c in ((-0.66, 0.030, SAGE), (-0.58, 0.016, STEEL), (-0.53, 0.012, BRASS), (0.62, 0.026, ORANGE)):
        things += pipe([(x, TALL - 0.075, -DEEP), (x, TALL - 0.075, DEEP)], r, c, 0.9)
    things += [box((0.24, 0.05, 0.035), (-0.60, TALL - 0.055, z), STEEL, 0.006) for z in (-1.2, -0.35, 0.35, 1.2)]
    things.append(tube([(0.62, TALL - 0.075, 0.35), (0.80, TALL - 0.10, 0.35), (1.12, TALL - 0.14, 0.35), (1.36, 2.28, 0.35), (WIDE - 0.045, 2.02, 0.35), (WIDE - 0.045, 1.60, 0.35), (WIDE - 0.045, 1.52, 0.30)], 0.026, ORANGE, sides=16, smooth=5))
    # A vent with a grille, where the air goes out
    things += [lathe([(0.105, 0), (0.105, 0.022), (0.095, 0.030), (0.078, 0.030), (0.074, 0.010)], ALUMINUM, (WIDE - 0.012, 0.56, 0.0), (0, 0, 90), sides=32), lathe([(0, 0.008), (0.08, 0.008)], BLACK, (WIDE - 0.012, 0.56, 0.0), (0, 0, 90), sides=28)]
    things += [box((0.008, 0.150, 0.004), (WIDE - 0.036, 0.485, -0.06 + 0.02 * i), STEEL, 0) for i in range(7)]
    # Two dials that repeat the pressure in and out
    for z in (-0.52, -0.74):
        things += [lathe([(0, 0), (0.066, 0), (0.070, 0.006), (0.070, 0.045), (0.062, 0.050), (0.058, 0.046), (0.058, 0.040), (0, 0.040)], ALUMINUM, (WIDE - 0.025, 1.62, z), (0, 0, 90), sides=30), lathe([(0, 0.0415), (0.057, 0.0415)], "moon_enamel #f2f0e4", (WIDE - 0.025, 1.62, z), (0, 0, 90), sides=30)]
        things += [box((0.001, 0.009, 0.0022), (WIDE - 0.0675, 1.62 + 0.047 * math.cos(a) - 0.0045 * 1, z + 0.047 * math.sin(a)), BLACK, 0) for a in (math.radians(-120 + 30 * i) for i in range(9))]
        things += [box((0.001, 0.046, 0.003), (WIDE - 0.0685, 1.615, z), ORANGE, 0), tube([(WIDE - 0.02, 1.55, z), (WIDE - 0.02, 1.30, z), (WIDE - 0.02, 1.12, z), (WIDE - 0.02, 1.07, z)], 0.007, BRASS, sides=8)]
    for thing in desk():
        thing.matrix_world = Matrix.Translation(game(1.5, 0, 0)) @ turned(0, -90, 0) @ thing.matrix_world
        things.append(thing)
    things += way_through(DEEP, 1) + way_through(-DEEP, -1)
    things += stripes(1.1, 0.14, -1.28, 0.0035, lying=True) + stripes(1.1, 0.14, 1.28, 0.0035, lying=True)
    bpy.context.view_layer.update()
    dusty(things)
    dusty(cloth, 1.9, 0.35)
    export(f"{MODELS}airlock.glb", {"trim": things + cloth}, baked=True)


def button():
    """The box with the button that calls the airlock."""
    start()
    things = [box((0.15, 0.22, 0.05), (0, -0.11, 0.022), WHITE, 0.016, steps=3), cut_out(rounded(0.115, 0.185, 0.012), 0.006, SAGE, (0, 0, 0.048), r=0.002),
              lathe([(0.050, 0), (0.050, 0.010), (0.044, 0.016), (0.037, 0.016), (0.036, 0.004)], ALUMINUM, (0, -0.022, 0.050), (90, 0, 0), sides=30), lathe([(0.034, 0), (0.034, 0.020), (0.029, 0.026), (0, 0.027)], ORANGE, (0, -0.022, 0.050), (90, 0, 0), sides=28),
              *[bolt((sx * 0.046, sy * 0.080, 0.050), (90, 0, 0), 0.005) for sx in (-1, 1) for sy in (-1, 1)], lathe([(0.012, 0), (0.012, 0.03), (0.016, 0.034), (0.016, 0.05)], STEEL, (0, -0.16, 0.022), sides=14)]
    export(f"{MODELS}call.glb", {"box": things})


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["hatch", "chamber", "button"]
    for name in wanted:
        globals()[name]()
    import slim
    for path in sorted(slim.FOLDER.glob("*.glb")):
        slim.slim(path)
