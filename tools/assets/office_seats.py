#!/usr/bin/env python3
"""Shapes the chairs of the offices: the office's own, and the 1980s office's. Fronts face -z on the
desk chairs, as people sit at them, and +z on the sofa and armchair."""
import sys
from shape_kit import *

WANT = sys.argv[1:]
BLACK = dict(color="#1a1b1d", rough=0.5)
CHROME = dict(color="#c9ccd0", rough=0.22, metal=1.0)
HIDE = dict(color="#26252a", rough=0.4)


def squircle(wide, thick, y, power=0.42, count=24, lean=0.0, bow=0.0):
    """A ring of a loft with soft corners. `bow` curves it around whoever sits there."""
    ring = []
    for k in range(count):
        a = math.tau * k / count
        x = math.copysign(abs(math.cos(a)) ** power, math.cos(a)) * wide / 2
        z = -math.copysign(abs(math.sin(a)) ** power, math.sin(a)) * thick / 2
        ring.append([x, y, z + lean - bow * (2 * x / wide) ** 2])
    return ring


def rib(y, count, deep):
    """How full a pad is at y from 0 to 1, with `count` channels sewn across it."""
    return 1 - deep * (1 - abs(math.sin(math.pi * y * count)) ** 0.35)


def back(wide, tall, thick, at, lean, channels=1, deep=0.35, bow=0.03, lumbar=0.02, rows=22, taper=0.08):
    """An upholstered back, its face toward -z."""
    rings = []
    for r in range(rows + 1):
        v = r / rows
        end = max(0, 1 - (abs(2 * v - 1)) ** 9) ** 0.4
        full = rib(v, channels, deep) if channels > 1 else 1
        w = wide * (1 - taper * v ** 2) * (0.90 + 0.10 * end)
        ring = squircle(w, 1, v * tall, bow=0)
        for p in ring:
            face = p[2] < 0
            p[2] *= thick * (0.25 + 0.75 * end) * (full if face else 0.86)
            p[2] += -bow * (2 * p[0] / wide) ** 2 - lumbar * math.sin(math.pi * min(1, v * 1.7)) + lumbar * 0.4
        rings.append(ring)
    return place(loft(rings, smooth=60), at, [-lean, 0, 0])


def seat(wide, deep, thick, at, channels=1, sink=0.35, rows=20):
    """A cushion to sit on, rolled over at the front (-z)."""
    rings = []
    for r in range(rows + 1):
        v = r / rows
        end = max(0, 1 - (abs(2 * v - 1)) ** 7) ** 0.42
        full = rib(v, channels, sink) if channels > 1 else 1
        ring = squircle(wide * (0.9 + 0.1 * end), 1, v * deep)
        for p in ring:
            top = p[2] < 0
            p[2] *= thick * (0.3 + 0.7 * end) * (full if top else 0.9)
            p[2] += 0.02 * max(0, 1 - v * 4) ** 2 # The front falls away.
            if top:
                p[2] += 0.012 * (1 - (2 * p[0] / wide) ** 2) * math.sin(math.pi * v) # And the middle is sat in.
        rings.append(ring)
    # Along y in the making, then laid down: its face up and its first ring to the front.
    thing = loft(rings, smooth=60)
    return bend(thing, lambda x, y, z: [x + at[0], at[1] + thick / 2 - z, at[2] - deep / 2 + y])


def flip_faces(thing):
    edit = bmesh.new()
    edit.from_mesh(thing.data)
    bmesh.ops.recalc_face_normals(edit, faces=edit.faces)
    edit.to_mesh(thing.data)
    edit.free()
    return thing


def piping(wide, deep, y, at, radius=0.004, power=0.42):
    path = [[p[0] + at[0], at[1], p[2] + at[2]] for p in squircle(wide, deep, y, power, 20)]
    return tube(path, radius, 5, closed=True, steps=1)


def caster(at, turn, scale=1.0):
    """Two small wheels under a hood."""
    out = []
    for s in (1, -1):
        wheel = lathe([[0, 0], [0.019, 0], [0.024, 0.003], [0.024, 0.0095], [0.019, 0.0125], [0, 0.0125]], sides=14, turn=[0, 0, -90])
        out.append(place(wheel, [0.0035 if s > 0 else -0.016, 0.024, 0]))
    hood = lathe([[0.0275, 0], [0.0275, 0.004], [0.021, 0.0175], [0.009, 0.025], [0, 0.026]], sides=14)
    out.append(place(bend(hood, lambda x, y, z: [x * 0.72, y, z]), [0, 0.0265, 0]))
    out.append(cylinder(0.006, 0.02, [0, 0.049, 0], sides=8, round=0))
    for thing in out:
        place(thing, at, [0, turn, 0], scale)
    return out


def star(reach, high, wide, paint_with, wheels=BLACK, hub=0.036, texture=None):
    """Five feet on casters."""
    legs = []
    for i in range(5):
        leg = loft([[[x * w, y + h, d] for x, y in ((0.5, -0.5 * t), (0.5, 0.2 * t), (0.28, 0.5 * t), (-0.28, 0.5 * t), (-0.5, 0.2 * t), (-0.5, -0.5 * t))]
                    for d, h, w, t in ((hub * 0.6, high, wide, 0.034), (reach * 0.45, high - 0.008, wide * 0.9, 0.028), (reach * 0.85, high - 0.022, wide * 0.72, 0.021), (reach, high - 0.027, wide * 0.6, 0.017), (reach + 0.008, high - 0.029, wide * 0.4, 0.01))], smooth=50)
        flip_faces(leg)
        legs.append(place(leg, [0, 0, 0], [0, i * 72, 0]))
        a = math.radians(i * 72)
        feet = caster([math.sin(a) * reach, 0, math.cos(a) * reach], i * 72 + 35 + i * 40)
        paint(feet, **wheels)
    legs.append(lathe([[0, high - 0.026], [hub, high - 0.026], [hub, high + 0.012], [hub * 0.75, high + 0.024], [0, high + 0.024]], sides=16))
    paint(legs, **paint_with)


def lift(low, top, sleeve=0.55):
    paint(lathe([[0.024, low], [0.024, low + (top - low) * sleeve], [0.0215, low + (top - low) * sleeve + 0.004], [0.014, low + (top - low) * sleeve + 0.004]], sides=16), **BLACK)
    paint(lathe([[0.0135, low + (top - low) * sleeve], [0.0135, top]], sides=12), **CHROME)


def lever(at, long=0.13):
    paint(tube([at, [at[0] + long * 0.6, at[1], at[2]], [at[0] + long, at[1] - 0.012, at[2] - 0.006]], 0.0035, 6, steps=2), **CHROME)
    paint(box([0.034, 0.007, 0.016], [at[0] + long, at[1] - 0.017, at[2] - 0.006], round=0.003), **BLACK)


def want(name):
    return not WANT or name in WANT


if want("office_chair"):
    start()
    cushion_ = seat(0.52, 0.5, 0.1, [0, 0.42, 0], channels=5, sink=0.2)
    rest = back(0.5, 0.63, 0.085, [0, 0.565, 0.222], 8, channels=7, deep=0.42, bow=0.028, lumbar=0.03, rows=35)
    head = back(0.3, 0.15, 0.075, [0, 1.195, 0.312], 8, bow=0.02, lumbar=0, rows=10)
    paint([cushion_, rest, head], **HIDE)
    paint([piping(0.5, 0.48, 0, [0, 0.452, 0], 0.0035)], color="#151417", rough=0.45)
    shell = back(0.46, 0.56, 0.03, [0, 0.6, 0.268], 8, bow=0.028, lumbar=0.03, rows=12)
    pan = box([0.44, 0.022, 0.42], [0, 0.405, 0], round=0.01)
    box_ = box([0.15, 0.045, 0.24], [0, 0.365, 0.02], round=0.012)
    spine = tube([[0, 0.375, 0.12], [0, 0.375, 0.25], [0, 0.42, 0.305], [0, 0.62, 0.302]], [0.022, 0.022, 0.02, 0.016], 8)
    paint([shell, pan, box_, spine], **BLACK)
    for x in (-0.09, 0.09):
        paint(tube([[x, 1.12, 0.318], [x, 1.23, 0.331]], 0.006, 8), **CHROME)
    for s in (1, -1):
        paint(tube([[s * 0.2, 0.41, 0.03], [s * 0.275, 0.415, 0.03], [s * 0.297, 0.45, 0.035], [s * 0.29, 0.56, 0.045], [s * 0.29, 0.64, 0.035]], [0.013, 0.014, 0.016, 0.014, 0.013], 8, steps=3), **CHROME)
        pad = loft([squircle(0.05 * w, t, y, 0.6, 12) for y, w, t in ((0, 0.5, 0.012), (0.012, 0.85, 0.024), (0.05, 1, 0.03), (0.2, 1.05, 0.03), (0.255, 0.9, 0.026), (0.27, 0.5, 0.012))], smooth=60)
        paint(bend(pad, lambda x, y, z: [s * 0.29 + x, 0.655 - z - 0.008 * max(0, (0.07 - y) / 0.07) ** 2, y - 0.115]), **HIDE)
    lift(0.09, 0.37)
    lever([0.06, 0.385, 0.0], 0.17)
    star(0.27, 0.098, 0.055, CHROME)
    save("office_chair", "Leather desk chair on casters", faces=5500, shade=0.75)

CLOTHS = {"Mustard": "#d9a436", "Rust": "#c75c2b", "Brown": "#7a5236"}


def cloth_of(color):
    return dict(color=color, rough=0.95, texture="fabric", tile=0.6)


if want("office80_task_chair"):
    start()
    parts = {}
    for i, (name, color) in enumerate(CLOTHS.items()):
        before = set(bpy.context.scene.objects)
        paint([seat(0.5, 0.48, 0.09, [0, 0.44, 0]), back(0.44, 0.38, 0.07, [0, 0.635, 0.232], 7, bow=0.045, lumbar=0.022, rows=16, taper=0.03)], **cloth_of(color))
        shell = back(0.425, 0.36, 0.03, [0, 0.645, 0.262], 7, bow=0.045, lumbar=0.022, rows=8, taper=0.03)
        tray = lathe([[0, 0.418], [0.2, 0.42], [0.232, 0.436], [0.237, 0.462], [0.2, 0.462]], sides=20)
        works = box([0.11, 0.04, 0.17], [0, 0.385, 0.03], round=0.008)
        knob = lathe([[0, 0], [0.012, 0], [0.017, 0.004], [0.017, 0.02], [0.012, 0.024], [0, 0.024]], [0, 0.47, 0.33], 10, [90, 0, 0])
        paint([shell, tray, works, knob], color="#2a2522", rough=0.4)
        paint(tube([[0, 0.4, 0.1], [0, 0.4, 0.27], [0, 0.44, 0.315], [0, 0.7, 0.292]], 0.0125, 8), **CHROME)
        lift(0.09, 0.4, 0.4)
        lever([0.04, 0.4, 0.0], 0.17)
        star(0.27, 0.095, 0.04, CHROME)
        if name == "Brown":
            for s in (1, -1):
                paint(tube([[s * 0.17, 0.425, 0.1], [s * 0.285, 0.43, 0.1], [s * 0.312, 0.47, 0.1], [s * 0.31, 0.62, 0.09], [s * 0.31, 0.655, 0.05], [s * 0.31, 0.657, -0.12]], 0.0115, 8, steps=3), **CHROME)
                paint(cushion([0.05, 0.03, 0.26], [s * 0.31, 0.66, -0.02], 0.35, cuts=3), color="#2a2522", rough=0.4)
        parts[name] = [thing for thing in bpy.context.scene.objects if thing not in before]
        for thing in parts[name]:
            place(thing, [i * 2.0, 0, 0])
    save("office80_task_chair", "Swivel chairs of the 1980s in three cloths", faces=10500, shade=0.7, parts=parts)

WALNUT = dict(color="#7a4a2c", rough=0.45, texture="wood", tile=0.8)

if want("office80_boss_chair"):
    start()
    paint([seat(0.58, 0.54, 0.13, [0, 0.42, 0], channels=3, sink=0.25), back(0.56, 0.74, 0.13, [0, 0.555, 0.262], 8, channels=4, deep=0.45, bow=0.05, lumbar=0.03, rows=32)], color="#2b1d16", rough=0.38)
    shell = back(0.54, 0.7, 0.04, [0, 0.575, 0.31], 8, bow=0.05, lumbar=0.03, rows=10)
    tray = box([0.5, 0.03, 0.46], [0, 0.4, 0], round=0.012)
    paint([shell, tray], **WALNUT)
    paint([box([0.14, 0.05, 0.22], [0, 0.355, 0.03], round=0.01), tube([[0, 0.38, 0.1], [0, 0.38, 0.29], [0, 0.44, 0.352], [0, 0.7, 0.34]], 0.02, 8)], **BLACK)
    for s in (1, -1):
        arm = tube([[s * 0.26, 0.42, -0.1], [s * 0.325, 0.43, -0.1], [s * 0.342, 0.5, -0.12], [s * 0.342, 0.625, -0.17], [s * 0.342, 0.65, -0.13], [s * 0.342, 0.65, 0.12], [s * 0.342, 0.61, 0.17], [s * 0.342, 0.49, 0.15], [s * 0.32, 0.43, 0.13], [s * 0.26, 0.42, 0.13]], 0.016, 8, steps=3)
        paint(arm, **WALNUT)
        paint(cushion([0.07, 0.045, 0.32], [s * 0.342, 0.662, -0.01], 0.4, cuts=4), color="#2b1d16", rough=0.38)
    lift(0.1, 0.38, 0.45)
    lever([0.06, 0.38, 0], 0.2)
    star(0.31, 0.105, 0.056, WALNUT)
    save("office80_boss_chair", "Executive chair of the 1980s", faces=5000, shade=0.75)

if want("office80_side_chair"):
    start()
    paint([seat(0.47, 0.47, 0.08, [0, 0.425, -0.005]), back(0.46, 0.36, 0.06, [0, 0.56, 0.23], 9, bow=0.03, lumbar=0.015, rows=14, taper=0.02)], **cloth_of("#c75c2b"))
    paint(back(0.45, 0.34, 0.02, [0, 0.57, 0.262], 9, bow=0.03, lumbar=0.015, rows=8, taper=0.02), color="#2a2522", rough=0.4)
    frame = [[-0.185, 0.835, 0.325], [-0.19, 0.7, 0.302], [-0.225, 0.54, 0.262], [-0.247, 0.48, 0.23], [-0.25, 0.425, 0.19], [-0.25, 0.415, 0.0], [-0.25, 0.41, -0.2], [-0.25, 0.375, -0.258], [-0.25, 0.2, -0.265], [-0.25, 0.045, -0.262], [-0.25, 0.013, -0.215], [-0.25, 0.013, 0.0],
             [-0.25, 0.013, 0.2], [-0.215, 0.013, 0.258], [0, 0.013, 0.262]]
    whole = frame + [[-x, y, z] for x, y, z in frame[-2::-1]]
    paint(tube(whole, 0.0115, 9, steps=2), **CHROME)
    paint([tube([[x, y, z], [x, y - 0.004, z - 0.045]], 0.012, 8) for x in (-0.187, 0.187) for y, z in ((0.8, 0.318), (0.7, 0.302))], **CHROME)
    paint([tube([[-0.25, 0.418, z], [0.25, 0.418, z]], 0.008, 6) for z in (-0.13, 0.13)], **CHROME)
    paint([box([0.03, 0.008, 0.05], [s * 0.25, 0, z], round=0.003) for s in (1, -1) for z in (-0.15, 0.16)], **BLACK)
    save("office80_side_chair", "Cantilever chair of the 1980s", faces=2700, shade=0.7)


def pillow(size, at, turn=(0, 0, 0), plump=0.32, color="#c75c2b"):
    """A box cushion with piped edges, a little crowned and slumped."""
    x, y, z = size
    thing = cushion([x, y, z], plump=plump, cuts=6)
    bend(thing, lambda a, b, c: [a, b + (0.018 * (1 - (2 * a / x) ** 2) * (1 - (2 * c / z) ** 2) if b > y * 0.5 else 0) + 0.004 * noise.noise(Vector((a * 9, b * 9, c * 9 + at[0]))), c])
    out = [thing]
    place(thing, at, turn)
    paint(out, **cloth_of(color))
    return out


def lounge(name, seats, wide, long, description):
    start()
    half = wide / 2
    paint([box([wide - 0.04, 0.09, 0.76], [0, 0.07, 0], round=0.006)], **(WALNUT | {"color": "#3e2314"}))
    paint([box([0.06, 0.07, 0.06], [s * (half - 0.12), 0, z], round=0.008) for s in (1, -1) for z in (-0.3, 0.3)], **BLACK)
    body = [finer(box([wide - 0.3, 0.2, 0.74], [0, 0.155, 0.0], round=0.03), 1)]
    rear = cushion([wide - 0.24, 0.62, 0.2], [0, 0.19, -0.3], 0.16, cuts=6)
    body.append(rear)
    for s in (1, -1):
        arm = cushion([0.19, 0.44, 0.84], [s * (half - 0.095), 0.155, 0], 0.17, cuts=6)
        body.append(arm)
        cap = loft([[[s * (half - 0.095) + a * w, 0.588 + b, z] for a, b in ((0.5, 0.004), (0.5, 0.014), (0.42, 0.022), (-0.42, 0.022), (-0.5, 0.014), (-0.5, 0.004))] for z, w in ((-0.27, 0.13), (-0.255, 0.165), (0.3, 0.175), (0.36, 0.165), (0.375, 0.12))], smooth=40)
        paint(flip_faces(cap), **(WALNUT | {"color": "#3e2314"}))
    paint(body, **cloth_of("#c75c2b"))
    for i in range(seats):
        x = (i - (seats - 1) / 2) * long
        pillow([long - 0.006, 0.17, 0.64], [x, 0.325, 0.085])
        pillow([long - 0.012, 0.38, 0.17], [x, 0.475, -0.185], [-11, 0, 0], 0.42)
        paint(piping(long - 0.03, 0.61, 0, [x, 0.462, 0.085], 0.0045, 0.3), color="#7c3a1c", rough=0.9)
    save(name, description, shade=0.75)


if want("office80_sofa"):
    lounge("office80_sofa", 3, 2.1, 0.58, "Sofa of the 1980s with loose cushions")
if want("office80_armchair"):
    lounge("office80_armchair", 1, 0.98, 0.61, "Armchair of the 1980s with loose cushions")
