#!/usr/bin/env python3
"""The fittings of workshops and machine halls: handwheels, gauges, knife switches,
fuses, a board of hand tools, a lathe, a drill press and a grinder's pedestal.

  tools/assets/works_things.py [NAME...]

One file, a node for each thing: art/models/works_things/. Every thing stands on its own
origin. Gauges, switches and the tool board face +Z from z = 0. The handwheel is 1 m
across around its origin, to be scaled.
"""
import math
import shape_kit
from shape_kit import *


def box(size, at=(0, 0, 0), round=0.004, steps=1, turn=(0, 0, 0)):
    return shape_kit.box(size, at, round if min(size) > 0.015 else 0, steps, turn)


def tube(path, radius, sides=6, closed=False, steps=2, caps=True):
    return shape_kit.tube(path, radius, min(sides, 6), closed, min(steps, 2), caps)


def slab(outline, thick, at=(0, 0, 0), round=0.002, turn=(0, 0, 0), steps=1):
    return shape_kit.slab(outline, thick, at, round, turn, steps)

PARTS = {}
STEEL = dict(color="#a9aca9", rough=0.32, metal=0.85)
IRON = dict(color="#4a4d4f", rough=0.55, metal=0.6)
BRASS = dict(color="#b8893e", rough=0.3, metal=0.85)
COPPER = dict(color="#b8703c", rough=0.3, metal=0.9)
BLACK = dict(color="#17181a", rough=0.35)
GREEN = dict(color="#1d4537", rough=0.34)
RED = dict(color="#7c1f16", rough=0.38)
WOOD = dict(color="#6b4527", rough=0.55)
BOARD = dict(color="#30473c", rough=0.75)
SHADOW = dict(color="#223329", rough=0.85)
SLATE = dict(color="#2c3032", rough=0.45)
CHINA = dict(color="#d9d5c6", rough=0.2)
FACE = dict(color="#efe6cc", rough=0.5)
INK = dict(color="#221a14", rough=0.6)


def put(thing, look, **more):
    paint(thing, **look, **more)
    return thing


def part(name, things):
    """A node for each finish, `name` and `name__2`, as tools/floors/made_things.py wants them."""
    finishes = {}
    for thing in things:
        finishes.setdefault(thing.data.materials[0].name, []).append(thing)
    for i, group in enumerate(finishes.values()):
        group[0]["origin"] = [0, 0, 0]
        PARTS[name if i == 0 else f"{name}__{i + 1}"] = group


def lying(outline, at, sides=18, sharp=40):
    """A lathe lying along +x from `at`."""
    return lathe(outline, at, max(7, sides * 2 // 3), turn=[0, 0, -90], sharp=sharp)


def facing(outline, at, sides=28, sharp=40):
    """A lathe whose axis runs toward +z from `at`."""
    return lathe(outline, at, max(6, sides * 2 // 3), turn=[90, 0, 0], sharp=sharp)


def screw(x, y, z, r=0.008, look=STEEL):
    return [put(facing([[r, 0], [r * 0.8, r * 0.55], [0, r * 0.7]], [x, y, z], 7), look),
            put(box([r * 1.5, r * 0.28, 0.002], [x, y - r * 0.14, z + r * 0.66], round=0), INK)]


def ring(radius, thick, at, look, sides=40, around="z"):
    flat = around == "z"
    path = [[at[0] + radius * math.cos(math.tau * i / sides), at[1] + (radius * math.sin(math.tau * i / sides) if flat else 0), at[2] + (0 if flat else radius * math.sin(math.tau * i / sides))] for i in range(sides)]
    return put(tube(path, thick, 8, closed=True, steps=1), look)


def handwheel():
    out = [ring(0.47, 0.034, [0, 0, 0], RED)]
    for i in range(5):
        a = math.tau * i / 5 + math.pi / 2
        path = []
        for k in range(6):
            r = 0.07 + 0.4 * k / 5
            b = a + 0.28 * math.sin(math.pi * k / 5)
            path.append([r * math.cos(b), r * math.sin(b), 0.045 * (1 - k / 5)])
        out.append(put(tube(path, [0.034, 0.028, 0.023, 0.022, 0.023, 0.028], 7, steps=2), RED))
    out.append(put(facing([[0.09, -0.03], [0.1, 0.02], [0.085, 0.075], [0.055, 0.095], [0, 0.098]], [0, 0, 0], 20), RED))
    out.append(put(facing([[0.052, 0.09], [0.05, 0.125], [0.04, 0.135], [0, 0.136]], [0, 0, 0], 6, sharp=30), BRASS))
    out.append(put(facing([[0.02, 0.13], [0.018, 0.165], [0, 0.17]], [0, 0, 0], 10), STEEL))
    part("handwheel", out)


def gauge():
    """0.2 in radius, as the face is. Scaled to fit."""
    r = 0.2
    out = [put(facing([[r * 1.2, 0], [r * 1.26, 0.012], [r * 1.26, 0.03], [r * 1.18, 0.038], [r * 1.12, 0.066], [r * 1.02, 0.074], [r * 0.96, 0.06], [r * 0.955, 0.04]], [0, 0, 0], 36), BRASS),
           put(facing([[r * 0.97, 0.038], [r * 0.97, 0.042], [0, 0.043]], [0, 0, 0], 36), FACE)]
    for i in range(21):
        t = 2.3 - i / 20 * 4.6
        long = 0.16 if i % 5 == 0 else 0.08
        mid = r * (0.86 - long / 2)
        out.append(put(box([r * (0.038 if i % 5 == 0 else 0.018), r * long, 0.0015], [-math.sin(t) * mid, math.cos(t) * mid - r * long / 2, 0.044], round=0), INK))
    out.append(put(box([r * 0.5, r * 0.1, 0.0015], [0, -r * 0.47, 0.044], round=0), INK))
    out.append(put(slab([[-r * 0.05, -r * 0.24], [r * 0.05, -r * 0.24], [r * 0.012, r * 0.76], [-r * 0.012, r * 0.76]], 0.004, [0, 0, 0.049], round=0, turn=[0, 0, -38]), RED))
    out.append(put(facing([[r * 0.1, 0.044], [r * 0.09, 0.06], [0, 0.065]], [0, 0, 0], 12), BRASS))
    for i in range(4):
        a = math.tau * i / 4 + math.pi / 4
        out += screw(r * 1.13 * math.cos(a) * 1.04, r * 1.13 * math.sin(a) * 1.04, 0.036, r * 0.045, BRASS)
    part("gauge", out)


def knife_switch(name, wide, tall, poles, shut=True):
    """A slate panel with hinged copper blades and porcelain fuses below."""
    out = [put(box([wide, tall, 0.028], [0, -tall / 2, 0.014], round=0.006), SLATE)]
    out += [t for x in (-wide / 2 + 0.018, wide / 2 - 0.018) for y in (-tall / 2 + 0.018, tall / 2 - 0.018) for t in screw(x, y, 0.028, 0.009, BRASS)]
    gap = wide * 0.62 / max(poles - 1, 1)
    low, high = -tall * 0.12, tall * 0.26
    for i in range(poles):
        x = (i - (poles - 1) / 2) * gap
        for y in (low, high):
            out.append(put(box([0.034, 0.022, 0.012], [x, y - 0.011, 0.034], round=0.003), COPPER))
            out += [put(box([0.005, 0.034, 0.034], [x + s * 0.009, y - 0.017, 0.054], round=0.0015), COPPER) for s in (-1, 1)]
            out.append(put(facing([[0.011, 0.028], [0.011, 0.04], [0.007, 0.047], [0, 0.048]], [x, y + (0.033 if y > 0 else -0.033), 0], 6, sharp=30), BRASS))
        out.append(put(box([0.009, high - low + 0.03, 0.016], [x, low - 0.012, 0.062], round=0.002), COPPER))
        # A porcelain fuse under each blade.
        fy = -tall * 0.34
        out.append(put(lathe([[0, 0], [0.02, 0], [0.024, 0.008], [0.017, 0.016], [0.017, 0.052], [0.024, 0.06], [0.02, 0.068], [0, 0.068]], [x, fy - 0.034, 0.05], 14), CHINA))
        out += [put(box([0.03, 0.012, 0.024], [x, y, 0.028], round=0.002), BRASS) for y in (fy - 0.044, fy + 0.032)]
    span = gap * (poles - 1) + 0.05
    out.append(put(box([span, 0.026, 0.022], [0, high - 0.04, 0.062], round=0.006), BLACK))
    out.append(put(facing([[0.011, 0.07], [0.011, 0.11]], [0, high - 0.027, 0], 10), BRASS))
    out.append(put(facing([[0, 0.105], [0.017, 0.11], [0.024, 0.135], [0.019, 0.165], [0.022, 0.178], [0.012, 0.19], [0, 0.192]], [0, high - 0.027, 0], 14), WOOD))
    part(name, out)


def wrench(x, top, long, z=0.0):
    w = long * 0.11
    head = [[-w * 0.3, -long * 0.16], [-w, -long * 0.09], [-w * 1.05, 0.0], [-w * 0.45, 0.012], [-w * 0.42, -long * 0.07], [w * 0.42, -long * 0.07], [w * 0.45, 0.012], [w * 1.05, 0.0], [w, -long * 0.09], [w * 0.3, -long * 0.16]]
    foot = [[w * 0.27, -long * 0.84]] + [[w * 0.85 * math.cos(a), -long * 0.9 + w * 0.85 * math.sin(a)] for a in [math.radians(60 - 40 * i) for i in range(8)]] + [[-w * 0.27, -long * 0.84]]
    outline = head + foot[::-1] if False else head + foot
    return [put(slab([[x + a, top + b] for a, b in outline[::-1]], 0.012, [0, 0, z + 0.03], round=0.003), STEEL),
            put(box([w * 0.14, long * 0.5, 0.002], [x, top - long * 0.75, z + 0.037], round=0), IRON),
            put(facing([[0.006, z], [0.006, z + 0.05], [0, z + 0.052]], [x, top + 0.004 - long * 0.035, 0], 8), IRON)]


def hammer(x, top, long, z=0.0):
    y = top - 0.03
    return [put(lathe([[0, 0], [0.019, 0.004], [0.021, 0.03], [0.014, long * 0.4], [0.011, long * 0.75], [0.013, long - 0.04], [0, long - 0.035]], [x, y - long + 0.02, z + 0.032], 10), WOOD),
            put(box([0.052, 0.038, 0.034], [x + 0.002, y - 0.02, z + 0.034], round=0.006), IRON),
            put(lying([[0, 0], [0.019, 0], [0.019, 0.02], [0.017, 0.028], [0, 0.03]], [x + 0.026, y - 0.001, z + 0.034], 12), STEEL),
            put(loft([[[x - 0.024, y - 0.02, z + 0.02], [x - 0.024, y - 0.02, z + 0.048], [x - 0.024, y + 0.016, z + 0.048], [x - 0.024, y + 0.016, z + 0.02]][::-1],
                      [[x - 0.075, y - 0.002, z + 0.03], [x - 0.075, y - 0.002, z + 0.038], [x - 0.075, y + 0.006, z + 0.038], [x - 0.075, y + 0.006, z + 0.03]][::-1]]), IRON)] + \
        [put(facing([[0.006, z], [0.006, z + 0.06], [0, z + 0.062]], [x + s * 0.028, y - 0.03, 0], 8), IRON) for s in (-1, 1)]


def screwdriver(x, top, long):
    y = top - long
    return [put(lathe([[0, 0], [0.005, 0], [0.0045, long * 0.48], [0.01, long * 0.5], [0, long * 0.52]], [x, y, 0.03], 10), STEEL),
            put(lathe([[0, 0], [0.011, 0.002], [0.012, 0.012], [0.017, 0.03], [0.018, long * 0.32], [0.012, long * 0.43], [0.014, long * 0.46], [0, long * 0.465]], [x, y + long * 0.52, 0.03], 8, sharp=30), WOOD),
            put(ring(0.014, 0.004, [x, y + long * 0.5, 0.03], BRASS, 14, "y"), BRASS)]


def clip(x, y):
    return put(box([0.05, 0.012, 0.04], [x, y, 0.02], round=0.003), IRON)


def toolboard():
    out = [put(box([2.4, 1.2, 0.022], [0, 0, 0.011], round=0.004), BOARD)]
    for y in (-0.05, 1.2):
        out.append(put(box([2.5, 0.055, 0.05], [0, y, 0.026], round=0.012), WOOD))
    for x in (-1.225, 1.225):
        out.append(put(box([0.05, 1.205, 0.04], [x, -0.002, 0.02], round=0.01), WOOD))
    out += [t for x in (-1.17, -0.2, 0.45, 1.17) for y in (0.03, 1.17) for t in screw(x, y, 0.022)]
    # Spanners, shortest first, on a rail of pegs.
    for i in range(7):
        long = 0.22 + i * 0.045
        x = -1.08 + i * 0.13
        out.append(put(box([0.07, long + 0.02, 0.001], [x, 1.07 - long - 0.01, 0.0225], round=0), SHADOW))
        out += wrench(x, 1.07, long, -0.001)
    for i, long in enumerate((0.3, 0.34, 0.38, 0.42)):
        out += hammer(0.0 + i * 0.17, 1.1, long)
    # Screwdrivers and files in a drilled shelf.
    out.append(put(box([0.62, 0.03, 0.075], [0.82, 0.86, 0.06], round=0.008), WOOD))
    for i in range(7):
        long = 0.26 + (i * 3 % 4) * 0.025
        out += screwdriver(0.57 + i * 0.083, 0.875 + long * 0.48, long)
    # A hand saw: a tapered blade with teeth and a handle with a hole.
    teeth = []
    for i in range(33):
        x = -0.1 + i * 0.017
        teeth += [[x, 0.20 - i * 0.00022], [x + 0.0085, 0.183 - i * 0.00022]]
    blade = [[-0.1, 0.32]] + teeth + [[0.46, 0.195], [0.465, 0.245]]
    out.append(put(slab(blade, 0.003, [0.0, 0, 0.03], round=0), STEEL))
    grip = slab([[-0.24, 0.17], [-0.19, 0.15], [-0.155, 0.19], [-0.08, 0.185], [-0.08, 0.33], [-0.15, 0.335], [-0.2, 0.32], [-0.245, 0.27], [-0.215, 0.235]], 0.03, [0, 0, 0.031], round=0.009)
    cut(grip, box([0.05, 0.085, 0.1], [-0.175, 0.207, 0.031], round=0.02))
    out.append(put(grip, WOOD))
    out += [t for p in ((-0.11, 0.21), (-0.105, 0.29), (-0.13, 0.31)) for t in screw(p[0], p[1], 0.046, 0.009, BRASS)]
    out += [clip(-0.17, 0.335), clip(0.38, 0.135)]
    # Pliers and calipers.
    for x, big in ((0.62, 1.0), (0.8, 0.8)):
        y = 0.56
        for s in (-1, 1):
            out.append(put(tube([[x + s * 0.012 * big, y + 0.11 * big, 0.034], [x + s * 0.02 * big, y + 0.05 * big, 0.034], [x - s * 0.004, y, 0.034 + s * 0.003]], [0.004, 0.009, 0.011], 8), IRON))
            out.append(put(tube([[x - s * 0.004, y, 0.034 + s * 0.003], [x - s * 0.035 * big, y - 0.09 * big, 0.034], [x - s * 0.03 * big, y - 0.19 * big, 0.034]], 0.0075, 8), RED if big == 1.0 else IRON))
        out += screw(x, y, 0.045, 0.013)
        out.append(put(facing([[0.006, 0], [0.006, 0.05], [0, 0.052]], [x, y + 0.025, 0], 8), IRON))
    for s in (-1, 1):
        out.append(put(tube([[1.0, 0.68, 0.035 + s * 0.004], [1.0 + s * 0.07, 0.55, 0.035], [1.0 + s * 0.085, 0.4, 0.035], [1.0 + s * 0.05, 0.31, 0.035], [1.0 + s * 0.02, 0.3, 0.035]], [0.008, 0.009, 0.007, 0.005, 0.003], 8), STEEL))
    out.append(put(facing([[0.028, 0.02], [0.028, 0.048], [0.016, 0.056], [0, 0.058]], [1.0, 0.68, 0], 20), BRASS))
    # A try square and a hacksaw frame.
    out.append(put(box([0.05, 0.2, 0.03], [-1.08, 0.13, 0.035], round=0.005), WOOD))
    out.append(put(box([0.26, 0.04, 0.004], [-0.925, 0.29, 0.03], round=0), STEEL))
    out.append(put(box([0.05, 0.012, 0.032], [-1.08, 0.33, 0.035], round=0.002), BRASS))
    out.append(put(tube([[-0.74, 0.22, 0.035], [-0.74, 0.34, 0.035], [-0.4, 0.34, 0.035], [-0.4, 0.22, 0.035]], 0.008, 8, steps=1), IRON))
    out.append(put(box([0.34, 0.013, 0.002], [-0.57, 0.215, 0.035], round=0), STEEL))
    out.append(put(tube([[-0.4, 0.23, 0.035], [-0.35, 0.16, 0.035], [-0.345, 0.11, 0.035]], [0.012, 0.018, 0.017], 10), WOOD))
    # Coils of wire on pegs.
    for x, look in ((-0.62, COPPER), (-0.34, IRON)):
        out += [ring(0.085 - i * 0.006, 0.006, [x + i * 0.004, 0.53 - i * 0.003, 0.038 + i * 0.008], look, 24) for i in range(4)]
        out.append(put(facing([[0.008, 0], [0.008, 0.08], [0, 0.082]], [x, 0.61, 0], 8), WOOD))
    # Punches and chisels standing in a rack.
    out.append(put(box([0.5, 0.05, 0.07], [0.05, 0.13, 0.055], round=0.008), WOOD))
    for i in range(8):
        x = -0.16 + i * 0.06
        out.append(put(lathe([[0, 0], [0.003 + (i % 3) * 0.003, 0], [0.008, 0.07], [0.008, 0.1]], [x, 0.18, 0.055], 6, sharp=30), STEEL))
        out.append(put(lathe([[0.012, 0], [0.013, 0.07 + (i % 4) * 0.012], [0.009, 0.085 + (i % 4) * 0.012], [0, 0.088 + (i % 4) * 0.012]], [x, 0.275, 0.055], 8), WOOD if i % 2 else BLACK))
    part("toolboard", out)


def wheel_small(at, r, around, look=STEEL):
    """A machine's handwheel with a knob."""
    x, y, z = at
    if around == "z":
        out = [ring(r, r * 0.11, [x, y, z], look, 24)]
        out += [put(tube([[x, y, z], [x + r * math.cos(a), y + r * math.sin(a), z]], r * 0.08, 6, steps=1), look) for a in (0.5, 2.6, 4.7)]
        out.append(put(facing([[r * 0.28, -0.03], [r * 0.26, 0.015], [0, 0.022]], [x, y, z], 12), look))
        out.append(put(facing([[0.008, 0], [0.012, 0.03], [0.009, 0.05], [0, 0.053]], [x, y + r, z], 10), BLACK))
    else:
        out = [put(tube([[x, y + r * math.cos(math.tau * i / 24), z + r * math.sin(math.tau * i / 24)] for i in range(24)], r * 0.11, 8, closed=True, steps=1), look)]
        out += [put(tube([[x, y, z], [x, y + r * math.cos(a), z + r * math.sin(a)]], r * 0.08, 6, steps=1), look) for a in (0.5, 2.6, 4.7)]
        out.append(put(lying([[r * 0.28, -0.03], [r * 0.26, 0.015], [0, 0.022]], [x, y, z], 12), look))
        out.append(put(lying([[0.008, 0], [0.012, 0.03], [0.009, 0.05], [0, 0.053]], [x, y + r, z], 10), BLACK))
    return out


def casting(rings, look=GREEN):
    """A casting from [half width, half depth, height, x, z] levels, with rounded corners."""
    made = []
    for w, d, y, x, z in rings:
        r = min(w, d) * 0.45
        points = []
        for cx, cz, start in ((w - r, d - r, 0), (-(w - r), d - r, 90), (-(w - r), -(d - r), 180), (w - r, -(d - r), 270)):
            for k in range(4):
                a = math.radians(start + k * 30)
                points.append([x + cx + r * math.cos(a), y, z + cz + r * math.sin(a)])
        made.append(points[::-1])
    return put(loft(made), look)


PLANK = dict(color="#c89a6a", rough=0.6, texture="wood", tile=0.9)
PLANK_DARK = dict(color="#8f6844", rough=0.65, texture="wood", tile=0.9)


def workbench(name="workbench"):
    """2.4 m long with its top at 0.92: thick planks, a drawer, a shelf and an iron vise."""
    out = []
    for i, z in enumerate((-0.3, -0.1, 0.1, 0.3)):
        out.append(put(box([2.22 - 0.004 * (i % 2), 0.075, 0.194], [0, 0.845, z], round=0.008), PLANK))
    for x in (-1.155, 1.155):
        out.append(put(box([0.09, 0.08, 0.8], [x, 0.843, 0], round=0.01), PLANK_DARK))
        out += [t for z in (-0.3, -0.1, 0.1, 0.3) for t in (put(lathe([[0.014, 0], [0.012, 0.006], [0, 0.008]], [x, 0.922, z], 8), IRON),)]
    for x in (-1.07, 1.07):
        for z in (-0.3, 0.3):
            out.append(put(box([0.1, 0.845, 0.1], [x, 0, z], round=0.018), PLANK_DARK))
            out.append(put(box([0.115, 0.04, 0.115], [x, 0, z], round=0.008), IRON))
        out.append(put(box([0.05, 0.09, 0.52], [x, 0.17, 0], round=0.01), PLANK_DARK))
        out.append(put(box([0.05, 0.13, 0.52], [x, 0.7, 0], round=0.008), PLANK_DARK))
    for z in (-0.33, 0.33):
        out.append(put(box([2.06, 0.11, 0.035], [0, 0.73, z], round=0.008), PLANK_DARK))
    for i, z in enumerate((-0.2, 0.0, 0.2)):
        out.append(put(box([2.2, 0.032, 0.19], [0, 0.218, z], round=0.006), PLANK))
    # A drawer hung under the top, and braces at the back.
    out.append(put(box([0.55, 0.16, 0.5], [0.58, 0.655, 0.09], round=0.008), PLANK_DARK))
    out.append(put(box([0.5, 0.125, 0.018], [0.58, 0.673, 0.345], round=0.008), PLANK))
    out.append(put(tube([[0.5, 0.74, 0.355], [0.5, 0.73, 0.385], [0.66, 0.73, 0.385], [0.66, 0.74, 0.355]], 0.008, 6, steps=1), BRASS))
    for s in (-1, 1):
        out.append(put(tube([[s * 1.05, 0.25, -0.33], [s * 0.45, 0.72, -0.33]], 0.022, 6, steps=1), PLANK_DARK))
    # The vise: two jaws, a screw and a sliding bar.
    x = -0.75
    out.append(put(box([0.2, 0.05, 0.13], [x, 0.92, 0.33], round=0.012), IRON))
    for z, dz in ((0.36, 0.0), (0.46, 0.0)):
        out.append(put(box([0.19, 0.1, 0.05], [x, 0.94, z], round=0.012), IRON))
        out.append(put(box([0.17, 0.022, 0.012], [x, 1.018, z + (0.026 if z < 0.4 else -0.026)], round=0.002), STEEL))
    out.append(put(facing([[0.022, 0.35], [0.022, 0.52], [0.033, 0.525], [0.033, 0.55], [0, 0.555]], [x, 0.965, 0], 14), STEEL))
    out.append(put(tube([[x - 0.1, 0.945, 0.538], [x + 0.09, 1.0, 0.538]], 0.008, 6, steps=1), STEEL))
    out += [put(lathe([[0, 0], [0.013, 0.004], [0.013, 0.016], [0, 0.02]], [x + dx, y - 0.01, 0.538], 8), STEEL) for dx, y in ((-0.1, 0.945), (0.09, 1.0))]
    part(name, out)


def drum(name, color):
    """A 55 gallon drum 0.57 across and 0.88 high: rolling hoops, rims, two bungs."""
    look = dict(color=color, rough=0.45, metal=0.2)
    r = 0.278
    outline = [[0, 0.012], [r - 0.012, 0.012], [r - 0.008, 0], [r + 0.008, 0.004], [r + 0.006, 0.022], [r - 0.004, 0.03]]
    for y in (0.29, 0.59):
        outline += [[r - 0.004, y - 0.028], [r + 0.012, y - 0.012], [r + 0.012, y + 0.012], [r - 0.004, y + 0.028]]
    outline += [[r - 0.004, 0.85], [r + 0.006, 0.858], [r + 0.008, 0.876], [r - 0.008, 0.88], [r - 0.012, 0.866], [0, 0.866]]
    out = [put(lathe(outline, [0, 0, 0], 24), look)]
    for x, z, bung in ((0.13, 0.08, 0.034), (-0.16, -0.05, 0.022)):
        out.append(put(lathe([[bung, 0.866], [bung, 0.878], [bung * 0.6, 0.882], [0, 0.882]], [x, 0, z], 8, sharp=30), STEEL))
    part(name, out)


def pressure_tank():
    """2.5 m of horizontal tank on two cradles, its middle 0.7 up."""
    paint_ = dict(color="#7d877c", rough=0.42, metal=0.25)
    cy, r = 0.7, 0.6
    shell = [[0, 0], [0.2, 0.015], [0.4, 0.06], [0.53, 0.12], [r, 0.2], [r, 0.22], [r + 0.012, 0.225], [r + 0.012, 0.255], [r, 0.26],
             [r, 1.22], [r + 0.012, 1.225], [r + 0.012, 1.275], [r, 1.28],
             [r, 2.24], [r + 0.012, 2.245], [r + 0.012, 2.275], [r, 2.28], [r, 2.3], [0.53, 2.38], [0.4, 2.44], [0.2, 2.485], [0, 2.5]]
    out = [put(lathe(shell, [-1.25, cy, 0], 32, turn=[0, 0, -90]), paint_)]
    for x in (-0.75, 0.75):
        saddle = [[-0.5, 0], [0.5, 0], [0.5, 0.45]] + [[0.585 * math.cos(math.radians(a)), cy + 0.605 * math.sin(math.radians(a))] for a in range(-32, -149, -13)] + [[-0.5, 0.45]]
        out.append(put(slab(saddle, 0.11, [x, 0, 0], round=0.008, turn=[0, 90, 0]), IRON))
        out.append(put(box([0.24, 0.035, 1.08], [x, 0, 0], round=0.008), IRON))
        out += [put(lathe([[0.022, 0], [0.022, 0.02], [0, 0.023]], [x + dx, 0.035, dz], 6, sharp=30), STEEL) for dx in (-0.08, 0.08) for dz in (-0.48, 0.48)]
    # Manhole with its bolts, a nozzle, a gauge and the drain cock.
    out.append(put(lathe([[0.19, 0], [0.19, 0.07], [0.23, 0.072], [0.23, 0.1], [0.2, 0.108], [0, 0.125]], [0.3, cy + r - 0.02, 0], 24), IRON))
    out += [put(lathe([[0.016, 0], [0.016, 0.02], [0, 0.022]], [0.3 + 0.21 * math.cos(math.tau * i / 10), cy + r + 0.08, 0.21 * math.sin(math.tau * i / 10)], 6, sharp=30), STEEL) for i in range(10)]
    out.append(put(tube([[-0.6, cy + r - 0.02, 0], [-0.6, cy + r + 0.2, 0], [-0.6, cy + r + 0.2, -0.45]], 0.055, 8), dict(color="#7a3a30", rough=0.5)))
    out.append(put(lathe([[0.1, 0], [0.1, 0.03], [0, 0.032]], [-0.6, cy + r - 0.01, 0], 14), IRON))
    out.append(put(facing([[0.02, 0], [0.02, 0.04], [0.085, 0.045], [0.09, 0.08], [0.075, 0.088], [0.07, 0.082]], [0.55, cy + 0.2, 0.555], 24), BRASS))
    out.append(put(facing([[0.072, 0.082], [0, 0.083]], [0.55, cy + 0.2, 0.555], 24), FACE))
    out.append(put(slab([[-0.004, -0.015], [0.004, -0.015], [0.001, 0.055], [-0.001, 0.055]], 0.002, [0.55, cy + 0.2, 0.642], round=0, turn=[0, 0, -40]), INK))
    out.append(put(tube([[0.95, 0.14, 0.2], [0.95, 0.12, 0.6], [0.95, 0.12, 0.66]], 0.032, 8, steps=1), BRASS))
    out += wheel_small([0.95, 0.19, 0.64], 0.055, "z", RED)
    part("tank", out)


def fan():
    """A drum fan 0.9 across, its hub 0.45 up and facing +Z."""
    out = [put(facing([[0.42, -0.1], [0.455, -0.09], [0.46, -0.07], [0.445, -0.05], [0.445, 0.09], [0.46, 0.11], [0.455, 0.13], [0.42, 0.14], [0.415, 0.02], [0.42, -0.1]], [0, 0.45, 0], 36), GREEN)]
    out.append(put(facing([[0, -0.12], [0.09, -0.11], [0.11, -0.05], [0.1, -0.03], [0, -0.03]], [0, 0.45, 0], 18), IRON))
    out.append(put(facing([[0.075, -0.03], [0.08, 0.04], [0.05, 0.08], [0, 0.09]], [0, 0.45, 0], 18), IRON))
    for k in range(4):
        blade = slab([[0.04, -0.04], [0.14, -0.1], [0.3, -0.16], [0.385, -0.09], [0.39, 0.03], [0.33, 0.12], [0.18, 0.11], [0.06, 0.05]], 0.006, round=0)
        bend(blade, lambda x, y, z: [x, y * 0.82, z - y * 0.45 * min(1.0, x / 0.25)])
        place(blade, [0, 0.45, 0.01], [0, 0, k * 90 + 20])
        out.append(put(blade, STEEL))
    for r in (0.1, 0.19, 0.28, 0.37, 0.43):
        out.append(ring(r, 0.0045, [0, 0.45, 0.145], IRON, 32))
    for i in range(12):
        a = math.tau * i / 12
        out.append(put(tube([[0.04 * math.cos(a), 0.45 + 0.04 * math.sin(a), 0.17], [0.3 * math.cos(a), 0.45 + 0.3 * math.sin(a), 0.155], [0.44 * math.cos(a), 0.45 + 0.44 * math.sin(a), 0.135]], 0.004, 5), IRON))
    out.append(put(facing([[0.055, 0.155], [0.05, 0.175], [0, 0.182]], [0, 0.45, 0], 16), BRASS))
    for x in (-0.28, 0.28):
        out.append(put(box([0.07, 0.11, 0.24], [x, 0, 0], round=0.012), IRON))
    part("fan", out)


def bench(name, long, high, deep, legs):
    """A seat of long planks on `legs`: "oak" trestles or bent "steel" tube."""
    top = []
    wide = (deep - 0.014) / 3
    for i in range(3):
        top.append(put(box([long, 0.045, wide], [0, high - 0.045, -deep / 2 + wide / 2 + i * (wide + 0.007)], round=0.012), PLANK if legs == "oak" else PLANK_DARK))
    out = top
    ends = [-long / 2 + 0.2, long / 2 - 0.2] + ([0.0] if long > 2.1 else [])
    for x in ends:
        out.append(put(box([0.06, 0.045, deep * 0.92], [x, high - 0.09, 0], round=0.008), PLANK_DARK if legs == "oak" else IRON))
        if legs == "oak":
            for s_ in (-1, 1):
                leg = slab([[s_ * 0.02, high - 0.09], [s_ * 0.1, high - 0.09], [s_ * (deep * 0.62), 0], [s_ * (deep * 0.42), 0]][::-1 if s_ < 0 else 1], 0.048, [x, 0, 0], round=0.008, turn=[0, 90, 0])
                out.append(put(leg, PLANK_DARK))
            out.append(put(box([0.035, 0.06, deep * 0.7], [x, 0.14, 0], round=0.008), PLANK_DARK))
        else:
            z = deep * 0.4
            out.append(put(tube([[x, high - 0.09, -z * 0.7], [x, 0.03, -z], [x, 0.018, -z * 0.8], [x, 0.018, z * 0.8], [x, 0.03, z], [x, high - 0.09, z * 0.7]], 0.017, 6, steps=1), IRON))
            out += [put(box([0.05, 0.012, 0.045], [x, 0, s_ * z * 0.85], round=0.002), IRON) for s_ in (-1, 1)]
    if legs == "oak":
        out.append(put(box([long - 0.4, 0.07, 0.03], [0, 0.19, 0], round=0.008), PLANK_DARK))
        out += [put(box([0.05, 0.05, 0.012], [x + (0.045 if x < 0 else -0.045), 0.2, 0], round=0.006, turn=[0, 90, 45]), PLANK) for x in (-long / 2 + 0.2, long / 2 - 0.2)]
    part(name, out)


def stone_bench():
    """1.8 m of marble with a molded edge, on two scrolled black supports. The seat is 0.49 up."""
    marble = dict(color="#cdc6b4", rough=0.25, texture="hotel_marble_cream", tile=1.2)
    edge = [[-0.26, 0.405], [-0.245, 0.4], [-0.235, 0.415], [-0.255, 0.45], [-0.25, 0.48], [-0.23, 0.49], [0.23, 0.49], [0.25, 0.48], [0.255, 0.45], [0.235, 0.415], [0.245, 0.4], [0.26, 0.405]]
    slab_ = slab([[z, y] for z, y in edge][::-1], 1.84, [0, 0, 0], round=0.004, turn=[0, 90, 0])
    out = [put(slab_, marble)]
    side = [[0.0, 0.0], [0.2, 0.0], [0.215, 0.03], [0.2, 0.07], [0.15, 0.09], [0.12, 0.16], [0.125, 0.27], [0.165, 0.33], [0.215, 0.355], [0.225, 0.4]]
    outline = side + [[-z, y] for z, y in side[::-1]]
    for x in (-0.66, 0.66):
        out.append(put(slab(outline[1:-1], 0.13, [x, 0, 0], round=0.016, turn=[0, 90, 0]), SLATE))
        out += [put(lathe([[0.033, 0], [0.026, 0.012], [0, 0.018]], [x + s_ * 0.064, 0.22, 0], 12, turn=[0, 0, -90 * s_]), BRASS) for s_ in (-1, 1)]
    part("stone_bench", out)


def lobby_bench():
    """2.2 m: walnut slats on two bronze castings with splayed feet. The seat is 0.465 up."""
    bronze = dict(color="#8c713f", rough=0.32, metal=0.9)
    out = [put(box([2.2, 0.045, 0.118], [0, 0.42, z], round=0.016), dict(color="#8a5a37", rough=0.4, texture="wood", tile=0.9)) for z in (-0.21, -0.07, 0.07, 0.21)]
    side = [[0.29, 0.0], [0.29, 0.03], [0.21, 0.06], [0.15, 0.14], [0.13, 0.27], [0.18, 0.36], [0.27, 0.4], [0.27, 0.425]]
    outline = side + [[-z, y] for z, y in side[::-1]]
    for x in (-0.82, 0.82):
        frame = slab(outline[::-1], 0.06, [x, 0, 0], round=0.01, turn=[0, 90, 0])
        cut(frame, box([0.2, 0.17, 0.13], [x, 0.14, 0], round=0.05))
        out.append(put(frame, bronze))
        out += [put(lathe([[0.016, 0], [0.012, 0.006], [0, 0.009]], [x, 0.465, z], 8), bronze) for z in (-0.21, -0.07, 0.07, 0.21)]
    out.append(put(tube([[-0.82, 0.34, 0], [0.82, 0.34, 0]], 0.018, 6, steps=1), bronze))
    part("lobby_bench", out)


def buildings():
    """Buildings of a city model, each 0.125 by 0.2 by 0.082 before it is stretched."""
    dark = dict(color="#4a4b45", rough=0.4)
    tin = dict(color="#5e7d6c", rough=0.45, metal=0.4)
    stones = ["#c9bfa6", "#d6cdb6", "#bdb299", "#b59f8a"]

    def block(at, size, look):
        return put(shape_kit.box(size, at, 0.0015, 1), look)

    def windows(x, z, w, d, y0, y1, n):
        made = []
        for i in range(n):
            dx = -w / 2 + w * (i + 0.5) / n
            for side in (-1, 1):
                made.append(put(shape_kit.box([w / n * 0.45, y1 - y0, 0.001], [x + dx, y0, z + side * (d / 2 + 0.0003)], 0), dark))
        for i in range(max(2, int(n * d / w))):
            m = max(2, int(n * d / w))
            dz = -d / 2 + d * (i + 0.5) / m
            for side in (-1, 1):
                made.append(put(shape_kit.box([0.001, y1 - y0, d / m * 0.45], [x + side * (w / 2 + 0.0003), y0, z + dz], 0), dark))
        return made

    for k, color in enumerate(stones):
        look = dict(color=color, rough=0.85)
        out = []
        if k == 0: # A tower that steps back twice, with a water tank.
            for (w, d, y0, y1, n) in ((0.125, 0.082, 0, 0.11, 6), (0.09, 0.062, 0.11, 0.165, 4), (0.055, 0.044, 0.165, 0.19, 3)):
                out.append(block([0, y0, 0], [w, y1 - y0, d], look))
                out.append(block([0, y1 - 0.003, 0], [w + 0.005, 0.004, d + 0.005], look))
                out += windows(0, 0, w, d, y0 + 0.008, y1 - 0.01, n)
            out.append(put(lathe([[0.009, 0.19], [0.009, 0.198], [0, 0.206]], [0.012, 0, 0], 8, sharp=30), tin))
        elif k == 1: # Two slabs about a court, flat roofs with sheds.
            for x in (-0.033, 0.033):
                out.append(block([x, 0, 0], [0.056, 0.19, 0.082], look))
                out.append(block([x, 0.187, 0], [0.062, 0.006, 0.087], look))
                out += windows(x, 0, 0.056, 0.082, 0.014, 0.172, 3)
            out.append(block([0, 0, -0.022], [0.012, 0.16, 0.03], look))
            out.append(block([0.03, 0.19, 0.01], [0.02, 0.012, 0.025], tin))
        elif k == 2: # A row of three houses with pitched roofs.
            for i, x in enumerate((-0.042, 0, 0.042)):
                h = 0.15 + 0.012 * (i % 2)
                out.append(block([x, 0, 0], [0.038, h, 0.074], look))
                out += windows(x, 0, 0.038, 0.074, 0.02, h - 0.015, 2)
                out.append(put(slab([[-0.021, h], [0.021, h], [0, h + 0.035]], 0.078, [x, 0, 0], round=0), tin))
        else: # An office block with a cornice and a lantern on top.
            out.append(block([0, 0, 0], [0.118, 0.176, 0.076], look))
            out.append(block([0, 0.022, 0], [0.123, 0.004, 0.081], look))
            out.append(block([0, 0.172, 0], [0.127, 0.008, 0.084], look))
            out += windows(0, 0, 0.118, 0.076, 0.032, 0.162, 5)
            out.append(block([-0.02, 0.18, 0], [0.042, 0.016, 0.036], look))
            out.append(put(lathe([[0.012, 0.196], [0.009, 0.206], [0, 0.214]], [-0.02, 0, 0], 8), tin))
        part(f"building_{k}", out)


def lathe_machine():
    """3 m long. The chuck turns at [-0.55, 1.12, 0], the tool stands at [0.1, 1.11, 0.14]."""
    out = []
    # Two legs, waisted, on splayed feet.
    for x in (-1.15, 1.15):
        out.append(casting([[0.27, 0.31, 0, x, 0], [0.26, 0.3, 0.05, x, 0], [0.2, 0.24, 0.11, x, 0], [0.17, 0.2, 0.4, x, 0], [0.19, 0.23, 0.6, x, 0], [0.25, 0.26, 0.66, x, 0], [0.26, 0.27, 0.7, x, 0]]))
        out.append(put(box([0.2, 0.3, 0.012], [x, 0.2, 0.2], round=0.02), GREEN))
        out += [t for dx in (-0.07, 0.07) for dy in (0.23, 0.47) for t in screw(x + dx, dy, 0.207, 0.014)]
        out += [put(lathe([[0.022, 0], [0.022, 0.02], [0, 0.024]], [x + dx, 0.05, dz], 6, sharp=30), IRON) for dx in (-0.2, 0.2) for dz in (-0.26, 0.26)]
    # The bed: two cheeks with ribs, and ways on top.
    for z in (-0.15, 0.15):
        out.append(put(box([3.0, 0.14, 0.085], [0, 0.69, z], round=0.012), GREEN))
        out.append(put(slab([[-0.04, 0], [0.04, 0], [0.04, 0.012], [0, 0.045], [-0.04, 0.012]], 3.0, [0, 0.83, z], round=0.002, turn=[0, 90, 0]), STEEL))
    out += [put(box([0.06, 0.09, 0.26], [x, 0.71, 0], round=0.01), GREEN) for x in (-0.55, 0.05, 0.6)]
    out.append(put(box([2.2, 0.02, 0.62], [0, 0.58, 0], round=0.006), IRON))
    out.append(put(box([2.2, 0.05, 0.015], [0, 0.6, 0.305], round=0.005), IRON))
    for i in range(12):
        x, z = random.uniform(-0.8, 0.8), random.uniform(-0.2, 0.2)
        out.append(put(tube([[x, 0.605, z], [x + 0.02, 0.62, z + 0.015], [x + 0.038, 0.605, z]], 0.0025, 4, steps=3), BRASS if i % 3 else STEEL))
    # Headstock with its round-topped gear cover.
    out.append(casting([[0.34, 0.23, 0.84, -1.08, 0], [0.33, 0.22, 1.1, -1.08, 0], [0.29, 0.19, 1.26, -1.09, 0], [0.22, 0.13, 1.33, -1.1, 0]]))
    out.append(put(facing([[0.25, 0], [0.25, 0.04], [0.21, 0.07], [0, 0.075]], [-1.2, 1.08, 0.2], 28), GREEN))
    out += screw(-1.2, 1.08, 0.275, 0.03, BRASS)
    out.append(put(box([0.34, 0.09, 0.008], [-1.02, 0.95, 0.228], round=0.003), BRASS))
    out.append(put(lying([[0.07, 0], [0.07, 0.03], [0.11, 0.035], [0.11, 0.09], [0.085, 0.095], [0, 0.095]], [-0.75, 1.12, 0], 28), STEEL))
    out += [put(facing([[0.014, 0], [0.012, 0.04], [0, 0.045]], [x, 0.94, 0.23], 10), BLACK) for x in (-1.14, -0.98)]
    # Carriage, cross slide and tool post.
    out.append(put(box([0.34, 0.05, 0.42], [0.1, 0.875, 0.01], round=0.008), GREEN))
    out.append(put(box([0.13, 0.045, 0.5], [0.1, 0.92, 0.04], round=0.006), IRON))
    out.append(put(box([0.11, 0.04, 0.2], [0.1, 0.962, 0.14], round=0.006), STEEL))
    out.append(put(box([0.09, 0.07, 0.09], [0.1, 1.0, 0.17], round=0.008), IRON))
    out += [put(lathe([[0.01, 0], [0.01, 0.03], [0, 0.033]], [0.1 + dx, 1.07, 0.17 + dz], 6, sharp=30), STEEL) for dx in (-0.028, 0.028) for dz in (-0.028, 0.028)]
    out += wheel_small([0.1, 0.93, 0.33], 0.055, "z")
    out.append(put(box([0.36, 0.22, 0.05], [0.1, 0.62, 0.23], round=0.012), GREEN))
    out += wheel_small([0.0, 0.73, 0.31], 0.11, "z")
    out += wheel_small([0.22, 0.68, 0.29], 0.045, "z")
    # Leadscrew with its thread.
    out.append(put(lying([[0.022, 0], [0.022, 2.3]], [-1.05, 0.66, 0.235], 10), STEEL))
    out += [put(tube([[x, 0.66 + 0.024 * math.cos(math.tau * i / 6), 0.235 + 0.024 * math.sin(math.tau * i / 6)] for i in range(6)], 0.0035, 4, closed=True, steps=1), IRON) for x in [-0.82 + k * 0.044 for k in range(18)]]
    out.append(put(box([0.06, 0.09, 0.08], [1.27, 0.62, 0.22], round=0.01), GREEN))
    # Tailstock: a waisted base, the barrel and its wheel.
    out.append(casting([[0.17, 0.2, 0.875, 1.0, 0], [0.16, 0.19, 0.91, 1.0, 0], [0.09, 0.09, 0.97, 1.02, 0], [0.11, 0.1, 1.05, 1.02, 0], [0.13, 0.1, 1.1, 1.02, 0]]))
    out.append(put(lying([[0, 0], [0.05, 0], [0.075, 0.02], [0.085, 0.06], [0.085, 0.3], [0.07, 0.34], [0, 0.34]], [0.85, 1.12, 0], 24), GREEN))
    out.append(put(lying([[0, 0], [0.008, 0.02], [0.022, 0.09], [0.04, 0.1], [0.04, 0.23]], [0.62, 1.12, 0], 16), STEEL))
    out += wheel_small([1.24, 1.12, 0], 0.11, "x")
    out.append(put(lying([[0.02, 0], [0.02, 0.07]], [1.18, 1.12, 0], 10), STEEL))
    out.append(put(tube([[1.02, 1.19, 0.02], [1.0, 1.27, 0.08], [0.99, 1.29, 0.11]], 0.009, 8), STEEL))
    out.append(put(facing([[0.012, 0], [0.018, 0.02], [0, 0.04]], [0.99, 1.29, 0.1], 10), BLACK))
    part("lathe", out)


def drill_press():
    """The table's top is at 0.98 and the spindle at [0, _, 0.1]. The quill and handle are the script's."""
    out = [casting([[0.3, 0.4, 0, 0, 0], [0.29, 0.39, 0.05, 0, 0], [0.24, 0.34, 0.1, 0, 0]])]
    out += [put(box([0.035, 0.012, 0.36], [x, 0.097, 0.14], round=0.005), IRON) for x in (-0.12, 0.12)]
    out += [put(lathe([[0.022, 0], [0.022, 0.02], [0, 0.023]], [x, 0.09, z], 6, sharp=30), STEEL) for x in (-0.22, 0.22) for z in (-0.32, 0.32)]
    out.append(put(lathe([[0.15, 0], [0.15, 0.03], [0.1, 0.09], [0.085, 0.14]], [0, 0.09, -0.25], 24), GREEN))
    out.append(put(cylinder(0.075, 2.0, [0, 0.1, -0.25], sides=24), STEEL))
    # Table on its arm, with slots and a raised lip.
    out.append(put(lathe([[0.11, 0], [0.11, 0.16], [0.09, 0.18]], [0, 0.74, -0.25], 20), GREEN))
    out.append(put(box([0.14, 0.11, 0.3], [0, 0.8, -0.1], round=0.02), GREEN))
    out.append(put(lathe([[0.1, 0.87], [0.25, 0.93], [0.275, 0.94], [0.275, 0.978], [0.26, 0.98], [0.25, 0.972], [0, 0.972]], [0, 0, 0.08], 36), IRON))
    out += [put(box([0.03, 0.004, 0.16], [x, 0.971, z], round=0), BLACK) for x, z in ((-0.2, 0.08), (0.2, 0.08))]
    out.append(put(tube([[0.11, 0.84, -0.25], [0.2, 0.84, -0.25]], 0.014, 8, steps=1), STEEL))
    out += wheel_small([0.22, 0.84, -0.25], 0.06, "x", BLACK)
    # The head: a cast body round the column, a nose for the quill and a belt guard above.
    out.append(casting([[0.11, 0.2, 1.7, 0, -0.1], [0.13, 0.26, 1.78, 0, -0.09], [0.13, 0.29, 2.0, 0, -0.07], [0.1, 0.25, 2.08, 0, -0.08]]))
    out.append(put(lathe([[0.055, 1.6], [0.085, 1.63], [0.085, 1.74], [0.07, 1.76]], [0, 0, 0.1], 24), GREEN))
    out.append(put(lathe([[0.05, 1.585], [0.06, 1.59], [0.06, 1.61]], [0, 0, 0.1], 20), BRASS))
    for z, sizes in ((0.1, (0.15, 0.125, 0.1)), (-0.32, (0.09, 0.12, 0.15))):
        y = 2.09
        for r in sizes:
            out.append(put(lathe([[0.02, 0], [r - 0.012, 0], [r, 0.008], [r - 0.016, 0.02], [r, 0.034], [r - 0.012, 0.042], [0.02, 0.042]], [0, y, z], 28), IRON))
            y += 0.044
        out.append(put(lathe([[0.022, 0], [0.022, 0.03], [0, 0.034]], [0, y, z], 6, sharp=30), BRASS))
    out.append(put(tube([[0.115, 2.11, 0.1], [0, 2.11, 0.225], [-0.115, 2.11, 0.1], [-0.095, 2.11, -0.32], [0, 2.11, -0.42], [0.095, 2.11, -0.32]], 0.009, 8, closed=True, steps=1), BLACK))
    out.append(put(box([0.1, 0.12, 0.012], [0.135, 1.82, -0.02], round=0.004, turn=[0, 90, 0]), BRASS))
    out += [t for y in (1.76, 2.0) for t in screw(0.08, y, 0.2, 0.014, BRASS)]
    part("drill_press", out)


def grinder():
    """The wheels turn at [+-0.38, 1.08, 0] and are the script's."""
    out = [casting([[0.34, 0.25, 0, 0, 0], [0.33, 0.24, 0.04, 0, 0], [0.19, 0.17, 0.1, 0, 0], [0.12, 0.11, 0.4, 0, 0], [0.13, 0.12, 0.8, 0, 0], [0.2, 0.15, 0.9, 0, 0]])]
    out += [put(lathe([[0.02, 0], [0.02, 0.02], [0, 0.023]], [x, 0.04, z], 6, sharp=30), STEEL) for x in (-0.28, 0.28) for z in (-0.19, 0.19)]
    out.append(put(lying([[0, 0], [0.09, 0], [0.13, 0.03], [0.14, 0.07], [0.14, 0.41], [0.13, 0.45], [0.09, 0.48], [0, 0.48]], [-0.24, 1.08, 0], 28), GREEN))
    out += [put(tube([[x, 1.08 + 0.145 * math.cos(math.tau * i / 24), 0.145 * math.sin(math.tau * i / 24)] for i in range(24)], 0.007, 6, closed=True, steps=1), IRON) for x in (-0.09, -0.04, 0.04, 0.09)]
    out.append(put(box([0.12, 0.07, 0.012], [0, 1.05, 0.138], round=0.003), BRASS))
    out.append(put(facing([[0.02, 0], [0.018, 0.02], [0, 0.026]], [0, 0.94, 0.14], 12), RED))
    for side in (-1, 1):
        x = 0.38 * side
        out.append(put(lying([[0.02, 0], [0.02, 0.18]], [-0.42 if side < 0 else 0.24, 1.08, 0], 10), STEEL))
        arc = [[0.195 * math.cos(math.radians(a)), 0.195 * math.sin(math.radians(a))] for a in range(5, 236, 15)]
        for dx in (-0.052, 0.052):
            inner = [[0.07 * math.cos(math.radians(a)), 0.07 * math.sin(math.radians(a))] for a in range(235, 4, -23)]
            out.append(put(slab([[-p[0], p[1]] for p in (arc + inner)][::-1], 0.008, [x + dx, 1.08, 0], round=0.002, turn=[0, 90, 0]), GREEN))
        hood = [[[x + dx, 1.08 + 0.195 * math.sin(math.radians(a)), -0.195 * math.cos(math.radians(a))] for a in range(5, 236, 15)] for dx in (-0.055, 0.055)]
        points = hood[0] + hood[1]
        n = len(hood[0])
        faces = [(i, i + 1, i + 1 + n, i + n) for i in range(n - 1)]
        out.append(put(mesh(points, faces + [f[::-1] for f in faces]), GREEN))
        out.append(put(box([0.13, 0.018, 0.085], [x, 0.952, 0.215], round=0.004), STEEL))
        out.append(put(box([0.035, 0.05, 0.14], [x, 0.91, 0.15], round=0.006), IRON))
        out.append(put(tube([[0.12 * side, 0.93, 0.08], [x, 0.91, 0.1]], 0.018, 8, steps=1), IRON))
    part("grinder", out)


def steel_desk():
    """An office desk of pressed steel, 1.8 by 0.8, the top at 0.79."""
    body, front = dict(color="#66706a", rough=0.42, metal=0.35), dict(color="#76817a", rough=0.38, metal=0.35)
    out = [put(box([1.8, 0.028, 0.8], [0, 0.758, 0], round=0.01, steps=2), dict(color="#3f4d42", rough=0.55)),
           put(box([1.76, 0.03, 0.76], [0, 0.728, 0], round=0.004), STEEL),
           put(box([0.78, 0.32, 0.02], [0, 0.4, -0.33]), body)]
    out.append(put(tube([[-0.9, 0.772, -0.4], [0.9, 0.772, -0.4], [0.9, 0.772, 0.4], [-0.9, 0.772, 0.4]], 0.011, closed=True, steps=1), STEEL))
    for x in (-0.62, 0.62):
        out.append(put(box([0.46, 0.66, 0.72], [x, 0.07, 0], round=0.014), body))
        out += [put(box([0.05, 0.07, 0.05], [x + s * 0.19, 0, z], round=0.006), IRON) for s in (-1, 1) for z in (-0.3, 0.3)]
        for y, high in ((0.09, 0.3), (0.4, 0.15), (0.565, 0.15)):
            out.append(put(box([0.42, high, 0.016], [x, y, 0.364], round=0.006), front))
            out.append(put(tube([[x - 0.08, y + high - 0.04, 0.372], [x - 0.07, y + high - 0.04, 0.39], [x + 0.07, y + high - 0.04, 0.39], [x + 0.08, y + high - 0.04, 0.372]], 0.006, steps=1), STEEL))
            out.append(put(box([0.07, 0.028, 0.004], [x, y + high * 0.3, 0.374], round=0), FACE))
    part("steel_desk", out)


def padded_bench():
    """A waiting bench of orange vinyl rolls on a tube frame, 2 m, the seat at 0.48."""
    vinyl = dict(color="#c96a24", rough=0.42)
    out = []
    for x in (-0.66, 0, 0.66):
        out.append(put(box([0.645, 0.085, 0.42], [x, 0.395, 0.015], round=0.035, steps=3), vinyl))
        out.append(put(box([0.645, 0.3, 0.08], [x, 0.6, -0.21], round=0.035, steps=3, turn=[-8, 0, 0]), vinyl))
        for k in (-0.16, 0.0, 0.16):
            out.append(put(tube([[x + k, 0.482, -0.17], [x + k, 0.482, 0.2]], 0.004, steps=1), dict(color="#8e4515", rough=0.5)))
    out.append(put(box([2.0, 0.02, 0.4], [0, 0.375, 0.01]), BLACK))
    for x in (-0.93, -0.33, 0.33, 0.93):
        out.append(put(tube([[x, 0, 0.19], [x, 0.36, 0.17], [x, 0.37, -0.14], [x, 0.56, -0.25], [x, 0.86, -0.28]], 0.017, steps=1), STEEL))
        out.append(put(tube([[x, 0.36, -0.12], [x, 0, -0.23]], 0.017, steps=1), STEEL))
        out += [put(lathe([[0.026, 0], [0.022, 0.016], [0, 0.018]], [x, 0, z], 8), BLACK) for z in (0.19, -0.23)]
    out.append(put(tube([[-0.93, 0.16, 0.18], [0.93, 0.16, 0.18]], 0.012, steps=1), STEEL))
    part("padded_bench", out)


def charger():
    """A garage battery charger on two wheels, with a meter, knobs and clamps."""
    yellow = dict(color="#c4941f", rough=0.4, metal=0.2)
    out = [put(slab([[-0.2, 0], [0.2, 0], [0.2, 0.34], [0.13, 0.46], [-0.2, 0.46]], 0.4, [0, 0.17, 0], round=0.014, turn=[0, -90, 0], steps=2), yellow),
           put(box([0.43, 0.03, 0.42], [0, 0.14, 0]), IRON)]
    for x in (-0.23, 0.23):
        out.append(put(lying([[0, 0], [0.105, 0], [0.12, 0.012], [0.12, 0.038], [0.105, 0.05], [0, 0.05]], [x - 0.025, 0.12, -0.13], 16), BLACK))
        out.append(put(lying([[0.045, 0], [0.035, 0.012], [0, 0.016]], [x + (0.025 if x > 0 else -0.041), 0.12, -0.13], 10), STEEL))
        out.append(put(box([0.03, 0.15, 0.03], [x * 0.7, 0, 0.16]), IRON))
    out.append(put(tube([[-0.17, 0.5, -0.19], [-0.17, 0.82, -0.25], [0.17, 0.82, -0.25], [0.17, 0.5, -0.19]], 0.016, steps=2), STEEL))
    out.append(put(facing([[0.09, 0], [0.092, 0.018], [0.078, 0.024], [0.074, 0.01]], [0, 0.45, 0.2], 24), STEEL))
    out.append(put(facing([[0.075, 0.008], [0, 0.011]], [0, 0.45, 0.2], 24), FACE))
    for i in range(9):
        a = 1.2 - i * 0.3
        out.append(put(box([0.004, 0.014, 0.002], [-math.sin(a) * 0.056, 0.443 + math.cos(a) * 0.056, 0.212], round=0), INK))
    out.append(put(box([0.005, 0.072, 0.003], [0.018, 0.448, 0.215], round=0, turn=[0, 0, -30]), RED))
    for x in (-0.11, 0.11):
        out.append(put(facing([[0.032, 0], [0.028, 0.028], [0.02, 0.034], [0, 0.035]], [x, 0.31, 0.2], 12), BLACK))
        out.append(put(box([0.004, 0.03, 0.002], [x, 0.31, 0.236], round=0), FACE))
    out += [put(box([0.24, 0.008, 0.006], [0, y, 0.201], round=0), INK) for y in (0.2, 0.218, 0.236)]
    for side, look, path in ((-1, RED, [[-0.13, 0.26, 0.2], [-0.22, 0.12, 0.28], [-0.36, 0.016, 0.34], [-0.5, 0.016, 0.22], [-0.62, 0.022, 0.22]]), (1, BLACK, [[0.13, 0.26, 0.2], [0.18, 0.08, 0.34], [0.0, 0.016, 0.5], [-0.32, 0.016, 0.52], [-0.52, 0.022, 0.42]])):
        out.append(put(tube(path, 0.009, steps=2), look))
        end = path[-1]
        for up, lean in ((0.012, -7), (-0.012, 7)):
            out.append(put(box([0.11, 0.012, 0.028], [end[0] - 0.05, 0.016 + up, end[2]], round=0.003, turn=[0, 0, lean]), COPPER))
        out.append(put(box([0.06, 0.04, 0.034], [end[0], 0.002, end[2]], round=0.008), look))
    part("charger", out)


def rope_coil():
    """A coil of laid rope on a floor, 0.56 across."""
    hemp = dict(color="#8a744c", rough=0.95)
    turns, per = 6.0, 18
    out = []
    for strand in range(2):
        path = []
        for i in range(int(turns * per) + 1):
            t = i / per
            a = math.tau * t
            r = 0.255 - 0.014 * (t % 3) - 0.008 * math.sin(a * 2.3)
            y = 0.03 + 0.034 * (t // 3) + 0.008 * (t % 3) / 3 + 0.004 * math.sin(a * 3.1)
            if t >= 3:
                r -= 0.028
            twist = a * 7 + math.pi * strand
            path.append([(r + 0.009 * math.cos(twist)) * math.cos(a), y + 0.009 * math.sin(twist), (r + 0.009 * math.cos(twist)) * math.sin(a)])
        out.append(put(tube(path, 0.015, 5, steps=1), hemp))
    out.append(put(tube([[0.24, 0.09, 0], [0.31, 0.05, 0.1], [0.34, 0.022, 0.26], [0.27, 0.02, 0.38]], 0.02, steps=3), hemp))
    part("rope_coil", out)


def sunk_clock():
    """A great clock face lying on its back, 2.2 across."""
    out = [put(lathe([[0, 0], [1.04, 0], [1.1, 0.03], [1.11, 0.07], [1.06, 0.095], [1.0, 0.08], [0.98, 0.055]], [0, 0, 0], 40), dict(color="#55684f", rough=0.6, metal=0.5)),
           put(lathe([[0.99, 0.055], [0, 0.058]], [0, 0, 0], 40), dict(color="#b9b49a", rough=0.55))]
    out.append(put(ring(0.72, 0.008, [0, 0.062, 0], INK, around="y"), INK))
    for i in range(12):
        a = math.tau * i / 12
        strokes = (2, 1, 2, 3, 2, 1, 2, 3, 3, 2, 1, 2)[i]
        for k in range(strokes):
            off = (k - (strokes - 1) / 2) * 0.042
            x = math.sin(a) * 0.85 + math.cos(a) * off
            z = -math.cos(a) * 0.85 + math.sin(a) * off
            out.append(put(box([0.02, 0.006, 0.16], [x, 0.058, z], round=0, turn=[0, -math.degrees(a), 0]), INK))
    for a, long, wide in ((-1.0, 0.52, 0.06), (1.9, 0.82, 0.036)):
        hand = [put(box([wide, 0.012, long], [math.sin(a) * long * 0.4, 0.07, -math.cos(a) * long * 0.4], round=0, turn=[0, -math.degrees(a), 0]), IRON)]
        hand.append(put(ring(wide * 1.3, wide * 0.3, [math.sin(a) * long * 0.72, 0.078, -math.cos(a) * long * 0.72], IRON, 14, around="y"), IRON))
        out += hand
    out.append(put(lathe([[0.09, 0.06], [0.07, 0.1], [0, 0.11]], [0, 0, 0], 14), BRASS))
    part("sunk_clock", out)


start(7)
handwheel()
gauge()
knife_switch("knife_switch", 0.3, 0.46, 3)
knife_switch("knife_switch_small", 0.2, 0.34, 2)
toolboard()
workbench()
for name_, color_ in (("drum", "#5c6648"), ("drum_blue", "#35566a"), ("drum_red", "#7c3a2c"), ("drum_green", "#23382f")):
    drum(name_, color_)
pressure_tank()
fan()
bench("bench_trestle", 2.0, 0.47, 0.34, "oak")
bench("bench_mess", 2.3, 0.46, 0.3, "steel")
stone_bench()
lobby_bench()
buildings()
lathe_machine()
drill_press()
grinder()
steel_desk()
padded_bench()
charger()
rope_coil()
sunk_clock()
save("works_things", "Handwheel, gauge, knife switches, tool board, lathe, drill press and grinder", shade=0.5, parts=PARTS)
