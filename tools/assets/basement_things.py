#!/usr/bin/env python3
"""Makes the small things of the basement and the security floor that nobody gives away: coats, buckets, lanterns, tins.

  tools/assets/basement_things.py [NAME...]    All of them, or some, as art/models/basement_NAME/

Shapes and surfaces are the lost and found's: see freight_finds.py. Colors and soft shadow are in the points, and the
cloth, leather, wood and metal are gray pictures in art/textures/basement_things that all of them share, so that a
prop with many of these joins into few surfaces.
"""
import json
import math
import random
import sys

import bpy
import numpy

import freight_finds as finds
import shape_kit as kit
from freight_finds import BRASS, DARK, PALE, STEEL, T, ball, brass, curve, disc, fit, leather, look, melt, ribbon, ring, wood
from shape_kit import ROOT, TO_BLENDER, bend, box, copy, cushion, cylinder, finer, lathe, loft, place, rough_up, slab, soften, thin, tube

SHARED = "art/textures/basement_things"
WOOLS = {"black": "#2a2a2c", "navy": "#2c3a44", "rust": "#5a2f2a", "green": "#38442f", "tan": "#6e624a", "brown": "#4a3a2c", "olive": "#4e4a30"}
RED = "#8f2417"
# The most triangles, by the name or its start, or 1000. 9999 leaves it as it is, for things with thin labels. There are dozens of some of these in a room.
FACES = {"barrel": 9999, "glove": 600, "shoes": 2200, "candy_tin": 9999, "paper_cups": 9999, "bedding": 1100, "coat": 1900, "suit": 2200, "extinguisher": 9999, "lantern": 1200, "flashlight": 1100, "crate": 9999, "cracker_tin": 500, "money_bag": 700, "ration": 400, "mug": 9999, "plate": 320, "can": 9999, "boots": 800,
         "medicine": 9999, "mess_tray": 600, "pan": 600, "oil_can": 700, "wrench": 420, "trunk": 1500, "suitcase": 1100, "cello": 1300, "telephone": 1300, "straw_bale": 1600, "toys": 2000, "washing": 2400, "tree": 6000, "rocking_horse": 3000,
         "canoe": 2400, "rowboat": 2600, "coal_heap": 3000, "boulders": 1800, "mannequin": 2000}
things: dict = {}


def thing(about: str, **tints):
    """Keeps a shape, once for each named color, or once in all."""
    def keep(make):
        name = make.__name__.rstrip("_")
        for title, tint in (tints or {"": T}).items():
            things[name + ("_" + title if title else "")] = (make, about, tint)
        return make
    return keep


def oval(wide: float, deep: float, y: float, sides: int = 24, square: float = 1.0, at: tuple = (0, 0), wave: float = 0, folds: int = 7, phase: float = 0) -> list:
    """A ring for loft(). `square` below 1 has flatter sides, and `wave` is how deep its folds are."""
    points = []
    for i in range(sides):
        a = math.tau * i / sides
        by = 1 + wave * math.sin(a * folds + phase)
        x, z = (math.copysign(abs(v) ** square, v) for v in (math.cos(a), math.sin(a)))
        points.append((at[0] + x * wide * by, y, at[1] + z * deep * by))
    return points


# Clothes.

@thing("Overcoat on a hook", **WOOLS)
def coat(): # Hangs from the origin and is 1.02 m long. Cut as the hospital's coats are, in tweed.
    from garment_kit import Garment
    wool = dict(cloth="tweed", rough=0.95, tile=0.11)
    front = Garment([[-1.02, 0.225, 0.108], [-0.82, 0.2, 0.098], [-0.57, 0.18, 0.09], [-0.36, 0.182, 0.09], [-0.24, 0.182, 0.085], [-0.18, 0.152, 0.074], [-0.11, 0.1, 0.06], [-0.05, 0.05, 0.045], [-0.012, 0.03, 0.036]],
                    folds=0.017, waves=5, dark="#9a9a9a", seed=4, count=28)
    made = [front.body(12)]
    tints = made[0].data.attributes["tint"].data
    for v in made[0].data.vertices: # Between the lapels its back shows, in shade.
        if v.co.y > -0.48 and v.co.z > 0 and abs(v.co.x) < 0.012 + (v.co.y + 0.5) * 0.24:
            tints[v.index].vector = [c * 0.3 for c in tints[v.index].vector]
    for s in (1, -1):
        made.append(front.sleeve(s, [[0.194, -0.8, 0.05], [0.206, -0.68, 0.042], [0.211, -0.52, 0.02], [0.203, -0.38, 0], [0.185, -0.27, -0.004], [0.16, -0.2, -0.005], [0.132, -0.15, -0.005]], [0.05, 0.05, 0.053, 0.056, 0.055, 0.044, 0.012]))
        made.append(front.sleeve(s, [[0.194, -0.803, 0.05], [0.203, -0.74, 0.047]], [0.053, 0.053])) # A cuff
        made.append(front.strip([[s * 0.06, -0.5], [s * 0.22, -0.39], [s * 0.42, -0.29], [s * 0.56, -0.2], [s * 0.7, -0.12]], [0.005, 0.03, 0.042, 0.048, 0.034], 0.011, 0.004, "#ffffff", 2)) # A lapel
        made.append(front.strip([[s * 0.5, -0.15], [s * 0.9, -0.085], [s * 1.7, -0.05], [s * 3.12, -0.045]], [0.022, 0.028, 0.03, 0.03], 0.012, 0.005, "#ffffff", 2)) # The collar
        made.append(front.strip([[s * 0.62, -0.652], [s * 0.62, -0.612]], [0.068, 0.068], 0.012, 0.004, "#e8e8e8", 2)) # A flap over the pocket
    made.append(front.strip([[0.05, -1.0], [0.05, -0.75], [0.05, -0.5]], [0.003] * 3, 0.004, 0.004, "#808080", 1)) # Where it closes
    for one in made:
        look(one, **wool)
    for i in range(4):
        x, y, z = front.at(0.1, -0.53 - 0.11 * i, 0.006)
        made.append(look(cylinder(0.0115, 0.005, [x, y, z], 0.0015, 8, [90, 0, 0]), "#1c1613", rough=0.95))
    made.append(look(tube([(-0.02, -0.012, -0.02), (-0.012, 0.02, -0.012), (0.012, 0.02, -0.012), (0.02, -0.012, -0.02)], 0.0035, 5, steps=2), "t0.5", rough=0.95)) # The loop it hangs by
    for one in made:
        one["open"] = 1


@thing("Protective suit with a hood, on a hook", yellow="#d9ae38", ochre="#c89c34")
def suit(): # Stands 1.92 m, as the hook is there. Its feet are at the origin.
    rubber = dict(cloth="leather", rough=0.52, tile=0.5)
    parts = [loft([oval(w, d, y, 22, 0.85, (0, 0.13), v, 5, p) for y, w, d, v, p in [(0.9, 0.17, 0.095, 0.03, 0), (1.0, 0.195, 0.1, 0.04, 1), (1.15, 0.185, 0.092, 0.06, 2), (1.32, 0.205, 0.095, 0.03, 1), (1.47, 0.215, 0.085, 0.01, 0), (1.55, 0.17, 0.07, 0, 0), (1.6, 0.1, 0.075, 0, 0)]])]
    for side in (-1, 1):
        parts.append(tube([(side * 0.09, 0.98, 0.13), (side * 0.1, 0.72, 0.135), (side * 0.095, 0.42, 0.13), (side * 0.1, 0.1, 0.14)], [0.1, 0.088, 0.078, 0.083], 14, steps=5))
        parts.append(tube([(side * 0.17, 1.5, 0.13), (side * 0.235, 1.4, 0.135), (side * 0.265, 1.18, 0.14), (side * 0.27, 0.96, 0.165)], [0.06, 0.068, 0.058, 0.052], 12, steps=5))
    parts.append(loft([oval(w, d, y, 20, 0.9, (0, 0.14), 0.0) for y, w, d in [(1.55, 0.115, 0.09), (1.62, 0.128, 0.105), (1.72, 0.138, 0.115), (1.82, 0.125, 0.105), (1.89, 0.075, 0.065), (1.905, 0.03, 0.025)]]))
    skin = melt(parts, 0.013, 1150, 3)
    bend(skin, lambda x, y, z: [x, y + 0.0, z + 0.007 * math.sin(y * 62 + x * 21) * (0.15 < y < 1.5)])
    look(skin, T, **rubber)
    look(place(slab(curve([(-0.09, -0.05), (0.09, -0.05), (0.098, 0.05), (-0.098, 0.05)], 3), 0.012, round=0.004, steps=1), [0, 1.752, 0.25], [-3, 0, 0]), "#1b2422", rough=0.08, metal=0.1)
    look(tube([(x * 1.06, 1.752 + y * 1.08, 0.253) for x, y in curve([(-0.09, -0.05), (0.09, -0.05), (0.098, 0.05), (-0.098, 0.05)], 3)], 0.0075, 6, True, 1), "#20211f", rough=0.5)
    look(lathe([[0, 0], [0.043, 0], [0.047, 0.012], [0.047, 0.05], [0.041, 0.058], [0.041, 0.062], [0, 0.062]], [0, 1.628, 0.236], 18, [82, 0, 0]), "#3a4038", "worn", 0.5, 0.2)
    for i in range(3):
        look(ring(0.012 + i * 0.011, 0.002, [0, 1.6355, 0.2985], [-8, 0, 0], 14, 3), "#191b19")
    for side in (-1, 1):
        for y, r, x, z in ((0.13, 0.088, 0.1, 0.14),):
            look(ring(r, 0.008, [side * x, y, z], sides=16, around=5), "#23251f", rough=0.6)
        boot = melt([tube([(side * 0.1, 0.2, 0.13), (side * 0.1, 0.05, 0.125)], [0.066, 0.056], 12, steps=2), ball([0.058, 0.047, 0.13], [side * 0.102, 0.046, 0.19])], 0.011, 150, 4)
        bend(boot, lambda x, y, z: [x, max(0.004, y), z])
        look(boot, "#1c1e1c", rough=0.42)
        look(place(box([0.108, 0.018, 0.25], [0, 0, 0], 0.007, 1), [side * 0.102, 0, 0.185]), "#141514", rough=0.8)
        look(rough_up(tube([(side * 0.27, 1.0, 0.16), (side * 0.272, 0.93, 0.168), (side * 0.27, 0.86, 0.18), (side * 0.262, 0.79, 0.185)], [0.057, 0.048, 0.04, 0.016], 10, steps=3), 0.005, 0.04, side), "#1c1e1c", rough=0.45)
        look(tube([(side * 0.247, 0.9, 0.195), (side * 0.232, 0.86, 0.212)], [0.015, 0.011], 7, steps=1), "#1c1e1c", rough=0.45)
    look(tube([(0, 0.98, 0.232), (0.002, 1.2, 0.228), (0, 1.42, 0.228), (0, 1.53, 0.21)], 0.0055, 5, steps=3), "#3a3a34", "worn", 0.45, 0.5)
    look(tube([(-0.03, 1.9, 0.12), (0, 1.94, 0.1), (0.03, 1.9, 0.12)], 0.004, 5, steps=2), "#20211f")


def _shirt(color: str, at: list, wide: float, long: float, sleeves: float, seed: int):
    """A shirt, hung upside down by its hem as people do."""
    half = [(-wide, 0), (-wide * 0.98, -long * 0.55), (-wide * 1.02 - sleeves, -long * 0.3 - sleeves), (-wide * 1.18 - sleeves * 0.8, -long * 0.55 - sleeves), (-wide * 1.02, -long * 0.93), (-wide * 0.4, -long), (0, -long * 0.94)]
    outline = [(x, y) for x, y in half] + [(-x, y) for x, y in half[-2::-1]]
    sheet = finer(slab(outline, 0.011, round=0.0, steps=1), 2)
    bend(sheet, lambda x, y, z: [x, y - 0.012 * math.cos(x * 9), z + 0.03 * math.sin(x * 23 + seed) * min(1, -y * 3 + 0.05) + 0.012 * math.sin(x * 51 + y * 9 + seed)])
    return look(place(thin(sheet, 420), at), color, "cloth", 0.95, tile=0.1)


def _peg(x: float, y: float = 0.0):
    for z in (-0.0065, 0.0065):
        wood(box([0.011, 0.062, 0.006], [x, y - 0.045, z], 0.002, 1, [math.copysign(3, z), 0, 0]), "#b89a68", 0.7)


# Metal things.

@thing("Fire bucket with sand")
def fire_bucket():
    tin = dict(cloth="paint", rough=0.42, tile=0.3)
    look(lathe([[0, 0.012], [0.088, 0.012], [0.091, 0.0], [0.096, 0.0], [0.099, 0.012], [0.118, 0.13], [0.1195, 0.133], [0.121, 0.136], [0.1395, 0.247], [0.143, 0.25], [0.143, 0.257], [0.139, 0.26], [0.1355, 0.257], [0.13, 0.205]], sides=28), RED, **tin)
    sand = lathe([[0.0, 0.232], [0.04, 0.226], [0.09, 0.212], [0.131, 0.206]][::-1], sides=22, sharp=80)
    look(rough_up(finer(sand, 1), 0.006, 0.04, 4), "#a08c62", "plaster", 1.0, tile=0.12)
    for side in (-1, 1):
        look(place(box([0.006, 0.05, 0.034], [0, 0, 0], 0.002, 1), [side * 0.138, 0.208, 0], [0, 0, side * -9]), RED, **tin)
        look(ring(0.0105, 0.003, [side * 0.148, 0.238, 0], [0, 0, 90], 10, 5), STEEL, "worn", 0.4, 0.8)
    look(tube([(-0.148, 0.234, 0), (-0.146, 0.262, 0.002), (-0.1, 0.345, 0.01), (0, 0.385, 0.015), (0.1, 0.345, 0.01), (0.146, 0.262, 0.002), (0.148, 0.234, 0)], 0.0036, 6, steps=3), STEEL, "worn", 0.4, 0.8)


@thing("Fire extinguisher, 1950s")
def extinguisher(): # 0.56 m high, front to +z.
    look(lathe([[0, 0.012], [0.055, 0.012], [0.058, 0.0], [0.063, 0.0], [0.0655, 0.006], [0.0655, 0.022], [0.0625, 0.026], [0.0625, 0.385], [0.06, 0.41], [0.048, 0.436], [0.03, 0.451], [0.021, 0.455], [0.021, 0.47]], sides=22), "#a32418", "paint", 0.28, 0.1, tile=0.3)
    for y in (0.026, 0.384):
        look(ring(0.0628, 0.0022, [0, y, 0], sides=22, around=3), "#7d1a12", "paint", 0.35)
    brass(lathe([[0.024, 0.462], [0.025, 0.466], [0.025, 0.482], [0.019, 0.487], [0.016, 0.5], [0.016, 0.52], [0.011, 0.525], [0, 0.526]], sides=16))
    brass(place(cylinder(0.0075, 0.035, sides=10), [0, 0.507, 0.012], [90, 0, 0]))
    for y, tilt in ((0.522, -9), (0.541, -17)):
        look(place(box([0.021, 0.006, 0.12], [0, 0, 0.04], 0.0028, 1), [0, y, -0.018], [tilt, 0, 0]), "#23211f", "paint", 0.4, 0.2)
    look(ring(0.013, 0.0018, [0.027, 0.53, 0.01], [90, 0, 70], 12, 4), STEEL, rough=0.3, metal=0.9)
    look(tube([(0, 0.507, 0.044), (0.022, 0.5, 0.074), (0.062, 0.44, 0.066), (0.079, 0.34, 0.032), (0.081, 0.22, 0.012), (0.078, 0.15, 0.01)], 0.0085, 6, steps=3), "#1c1a19", "cloth", 0.7)
    brass(tube([(0.078, 0.152, 0.01), (0.0775, 0.135, 0.01), (0.077, 0.1, 0.01), (0.077, 0.065, 0.01)], [0.0105, 0.0105, 0.007, 0.011], 10, steps=1))
    look(tube([(0.062, 0.2, 0.01), (0.092, 0.2, -0.004), (0.093, 0.2, 0.022), (0.062, 0.2, 0.026)], 0.0024, 4, steps=1), STEEL, "worn", 0.4, 0.8)
    label = loft([[(0.0642 * math.sin(a), y, 0.0642 * math.cos(a)) for a in (-0.85 + 1.7 * i / 10 for i in range(11))] + [(0.0615 * math.sin(a), y, 0.0615 * math.cos(a)) for a in (0.85 - 1.7 * i / 10 for i in range(11))] for y in (0.17, 0.315)])
    look(label, "#d8ceb0", "card", 0.6)
    for y, h, w in ((0.288, 0.012, 0.6), (0.26, 0.005, 0.7), (0.248, 0.005, 0.7), (0.236, 0.005, 0.5), (0.19, 0.022, 0.25)):
        band = loft([[(0.0649 * math.sin(a), q, 0.0649 * math.cos(a)) for a in (-w + 2 * w * i / 6 for i in range(7))] + [(0.0635 * math.sin(a), q, 0.0635 * math.cos(a)) for a in (w - 2 * w * i / 6 for i in range(7))] for q in (y, y + h)])
        look(band, "#7d1a12" if h > 0.01 else "#4a4034", rough=0.6)


@thing("Storm lantern, without its glass", yellow="#d2a22c", red="#7a2018")
def lantern(): # 0.36 m to the top of its handle. The glass goes from 0.09 to 0.206.
    tin = dict(cloth="enamel", rough=0.35, tile=0.3)
    look(lathe([[0, 0.004], [0.074, 0.004], [0.076, 0.0], [0.081, 0.001], [0.083, 0.006], [0.083, 0.04], [0.08, 0.047], [0.05, 0.058], [0.042, 0.064], [0.042, 0.078], [0, 0.079]], sides=26), T, **tin)
    brass(lathe([[0, 0], [0.013, 0], [0.013, 0.007], [0.009, 0.01], [0, 0.01]], [0.057, 0.052, 0.02], 12, [0, 0, -14]))
    brass(lathe([[0.03, 0.078], [0.036, 0.082], [0.034, 0.092], [0.02, 0.104], [0.014, 0.106]], sides=16))
    look(lathe([[0.044, 0.203], [0.045, 0.21], [0.036, 0.222], [0.035, 0.24], [0.055, 0.246], [0.06, 0.251], [0.052, 0.262], [0.024, 0.277], [0.022, 0.284], [0, 0.288]], sides=22), T, **tin)
    for side in (-1, 1):
        look(tube([(side * 0.068, 0.04, 0), (side * 0.09, 0.07, 0), (side * 0.096, 0.15, 0), (side * 0.088, 0.225, 0), (side * 0.05, 0.253, 0)], [0.0095, 0.009, 0.0085, 0.0085, 0.008], 8, steps=3), T, **tin)
        brass(ball(0.0055, [side * 0.1, 0.19, 0], sides=8), STEEL)
    for a in (45, 135):
        look(tube([(0.057 * math.cos(math.radians(a + 360 * i / 16)), 0.108 + 0.052 * (1 - math.cos(math.tau * i / 16)) / 1.0 * 0.95, 0.057 * math.sin(math.radians(a)) * math.cos(math.tau * i / 16)) for i in range(16)], 0.0015, 4, True, 1), STEEL, rough=0.35, metal=0.8)
    look(tube([(-0.1, 0.19, 0), (-0.108, 0.24, 0), (-0.09, 0.31, 0), (-0.04, 0.35, 0), (0, 0.357, 0), (0.04, 0.35, 0), (0.09, 0.31, 0), (0.108, 0.24, 0), (0.1, 0.19, 0)], 0.0026, 5, steps=2), STEEL, "worn", 0.4, 0.8)


@thing("Rubber flashlight")
def flashlight(): # Lies along z with its glass to +z, 0.2 m long.
    lay = dict(turn=[90, 0, 0])
    look(place(lathe([[0, 0], [0.013, 0], [0.0165, 0.003], [0.0175, 0.008], [0.0175, 0.024], [0.016, 0.026], [0.016, 0.03]], sides=20), [0, 0.028, -0.1], **lay), "#1b1c1d", rough=0.45)
    look(place(lathe([[0.0158, 0.0], [0.0158, 0.1], [0.0165, 0.104]], sides=20), [0, 0.028, -0.07], **lay), "#26282a", "paint", 0.4)
    for i in range(9):
        look(ring(0.016, 0.0012, [0, 0.028, -0.062 + i * 0.0085], [90, 0, 0], 18, 4), "#1b1c1d", rough=0.5)
    look(place(lathe([[0.0165, 0], [0.018, 0.008], [0.0265, 0.034], [0.028, 0.038], [0.028, 0.058], [0.0265, 0.061], [0.0245, 0.061], [0.0242, 0.057]], sides=24), [0, 0.028, 0.034], **lay), "#1b1c1d", rough=0.45)
    for i in range(12):
        a = math.tau * i / 12
        look(box([0.004, 0.003, 0.016], [0.0278 * math.cos(a), 0.0265 + 0.0278 * math.sin(a), 0.082], 0.001, 1), "#1b1c1d", rough=0.5)
    look(place(lathe([[0.008, 0], [0.0243, 0.012]][::-1], sides=22), [0, 0.028, 0.078], **lay), "#d5d9da", rough=0.12, metal=0.95)
    look(place(ball([0.0045, 0.0045, 0.006]), [0, 0.028, 0.082]), "#f5ecc8", rough=0.1)
    look(box([0.013, 0.005, 0.032], [0, 0.043, 0.0], 0.002, 1), "#3a3c3e", rough=0.4)
    look(box([0.0085, 0.005, 0.013], [0, 0.0465, 0.004], 0.002, 1), "#a63a2c", rough=0.4)
    look(ring(0.008, 0.0014, [0, 0.02, -0.105], [0, 0, 90], 10, 4), STEEL, rough=0.3, metal=0.9)


@thing("Pan on a hook")
def pan(): # Hangs from the origin, its bottom to -z. 0.26 m across and 0.42 m long.
    dish = lathe([[0, 0.0], [0.108, 0.0], [0.115, 0.004], [0.13, 0.062], [0.1325, 0.065], [0.131, 0.0675], [0.1275, 0.0655], [0.112, 0.008], [0.106, 0.005], [0, 0.005]], sides=32)
    look(place(dish, [0, -0.292, -0.066], [90, 0, 0]), "#8b938a", "worn", 0.34, 0.8, tile=0.25)
    look(place(tube([(0, -0.165, -0.012), (0, -0.14, 0.006), (0, -0.09, 0.004), (0, -0.03, 0.0)], [0.0105, 0.0095, 0.0085, 0.0095], 8, steps=3), scale=[1.25, 1, 0.7]), "#2a2826", "paint", 0.5)
    look(ring(0.011, 0.003, [0, -0.013, 0], [90, 0, 0], 14, 6), "#2a2826", "paint", 0.5)
    for x in (-0.012, 0.012):
        look(ball([0.0045, 0.0045, 0.003], [x, -0.172, -0.0085], sides=8), STEEL, rough=0.3, metal=0.9)
    look(box([0.042, 0.03, 0.004], [0, -0.188, -0.0135], 0.0015, 1), "#8b938a", "worn", 0.35, 0.8)


@thing("Oil can with a long spout", copper="#8f5a36")
def oil_can():
    tin = dict(cloth="worn", rough=0.38, metal=0.35, tile=0.2)
    look(lathe([[0, 0], [0.05, 0], [0.0535, 0.003], [0.054, 0.008], [0.0525, 0.012], [0.052, 0.05], [0.049, 0.062], [0.024, 0.088], [0.014, 0.094], [0.0135, 0.1]], sides=24), T, **tin)
    brass(lathe([[0.0155, 0.096], [0.0165, 0.099], [0.0165, 0.108], [0.011, 0.112], [0.007, 0.116]], sides=12))
    brass(tube([(0, 0.112, 0), (0.01, 0.15, 0), (0.05, 0.215, 0), (0.105, 0.265, 0)], [0.0065, 0.0055, 0.004, 0.0022], 8, steps=4), STEEL)
    look(tube([(-0.05, 0.02, 0), (-0.077, 0.03, 0), (-0.083, 0.062, 0), (-0.066, 0.09, 0), (-0.02, 0.095, 0)], [0.005, 0.0052, 0.0052, 0.005, 0.0045], 7, steps=3), T, **tin)
    brass(place(box([0.055, 0.004, 0.016], [0, 0, 0], 0.0018, 1), [-0.045, 0.106, 0], [0, 0, 16]))


@thing("Open wrench")
def wrench(): # Hangs flat against the wall at z = 0 and is 0.4 m long, its middle at the origin.
    jaw = [(-0.03, -0.012), (-0.034, 0.02), (-0.026, 0.045), (-0.0125, 0.052), (-0.0125, 0.02), (0.0125, 0.02), (0.0125, 0.052), (0.028, 0.044), (0.034, 0.018), (0.028, -0.014), (0.0115, -0.034)]
    line = [(0.0105, -0.12), (-0.0105, -0.12), (-0.0115, -0.034)]
    head = slab([*jaw[::-1][::-1], *line], 0.014, round=0.0025, steps=1)
    look(place(head, [0, 0.145, 0.009], [0, 0, 12]), "#8f9490", "worn", 0.34, 0.85, tile=0.2)
    look(place(box([0.02, 0.27, 0.008], [0, 0, 0], 0.003, 1), [0, -0.135, 0.009]), "#8f9490", "worn", 0.36, 0.85, tile=0.2)
    look(place(box([0.01, 0.2, 0.0095], [0, 0, 0], 0.003, 1), [0, -0.1, 0.009]), "#6c716e", "worn", 0.5, 0.7, tile=0.2)
    look(place(lathe([[0.0145, 0], [0.028, 0.0], [0.03, 0.002], [0.03, 0.012], [0.028, 0.014], [0.0145, 0.014], [0.0145, 0.0]], sides=20), [0, -0.16, 0.002], [90, 0, 0]), "#8f9490", "worn", 0.34, 0.85, tile=0.2)


@thing("Stoker's shovel")
def coal_shovel(): # Lies along z, its blade to -z, 1.13 m long.
    rows = []
    for z, wide, side, back in ((-0.525, 0.112, 0.004, 0.0), (-0.5, 0.128, 0.012, 0.0), (-0.42, 0.139, 0.034, 0.0), (-0.3, 0.14, 0.046, 0.0), (-0.21, 0.134, 0.052, 0.004), (-0.175, 0.112, 0.056, 0.02), (-0.158, 0.07, 0.056, 0.042)):
        top = [(x * wide, back + 0.003 + (side - back) * max(0, (abs(x) - 0.72) / 0.28) ** 1.6, z) for x in (-1, -0.95, -0.88, -0.78, -0.4, 0, 0.4, 0.78, 0.88, 0.95, 1)]
        rows.append(top + [(x * 1.012, y - 0.004, q) for x, y, q in top[::-1]])
    look(loft(rows), "#6d706e", "worn", 0.42, 0.75, tile=0.3)
    look(tube([(0, 0.03, -0.2), (0, 0.045, -0.15), (0, 0.062, -0.08), (0, 0.072, 0.0)], [0.012, 0.0205, 0.021, 0.02], 12, steps=3), "#5a5d5b", "worn", 0.45, 0.75, tile=0.2)
    for z in (-0.06, -0.02):
        brass(ball([0.005, 0.003, 0.005], [0, 0.088 + z * 0.12, z], sides=8), STEEL)
    wood(tube([(0, 0.066, -0.05), (0, 0.078, 0.1), (0, 0.081, 0.3), (0, 0.08, 0.53)], [0.0165, 0.0175, 0.0165, 0.017], 10, steps=3), "#6b4627")
    for x in (-1, 1):
        look(tube([(0, 0.08, 0.5), (x * 0.018, 0.08, 0.53), (x * 0.052, 0.08, 0.565), (x * 0.058, 0.08, 0.61)], [0.012, 0.01, 0.0085, 0.0085], 7, steps=3), "#5a5d5b", "worn", 0.45, 0.75, tile=0.2)
    wood(place(lathe([[0, -0.058], [0.0135, -0.058], [0.0165, 0], [0.0135, 0.058], [0, 0.058]], sides=12), [0, 0.08, 0.6], [0, 0, 90]), "#6b4627")


@thing("Pickaxe")
def pickaxe(): # Stands on the end of its handle, 0.98 m high. Its points are along x.
    wood(place(tube([(0, 0, 0), (0, 0.1, 0), (0, 0.5, 0), (0, 0.85, 0), (0, 0.98, 0)], [0.017, 0.0165, 0.0155, 0.018, 0.022], 10, steps=2), scale=[1, 1, 1.35]), "#7a5532")
    iron = dict(cloth="worn", rough=0.5, metal=0.7, tile=0.2)
    rows = []
    for x, y, h, d in ((-0.3, 0.872, 0.004, 0.005), (-0.285, 0.88, 0.009, 0.009), (-0.18, 0.921, 0.015, 0.014), (-0.05, 0.942, 0.019, 0.018), (0, 0.944, 0.024, 0.032), (0.05, 0.942, 0.018, 0.019), (0.16, 0.926, 0.012, 0.021), (0.24, 0.9, 0.007, 0.029), (0.272, 0.884, 0.003, 0.034)):
        rows.append([(x, y - h, -d), (x, y - h, d), (x, y - h * 0.6, d * 1.12), (x, y + h * 0.6, d * 1.12), (x, y + h, d), (x, y + h, -d), (x, y + h * 0.6, -d * 1.12), (x, y - h * 0.6, -d * 1.12)])
    look(loft(rows), "#565b5c", **iron)


@thing("Digging spade")
def spade(): # Stands on its blade, 1.13 m high, front to +z.
    rows = []
    for y, wide, bow in ((0.0, 0.02, 0.0), (0.02, 0.055, 0.002), (0.07, 0.088, 0.008), (0.16, 0.103, 0.014), (0.26, 0.106, 0.014), (0.29, 0.1, 0.012), (0.3, 0.06, 0.01)):
        front = [(x * wide, y, -bow * (1 - x * x) + 0.004) for x in (-1, -0.7, -0.35, 0, 0.35, 0.7, 1)]
        rows.append(front + [(x, y, z - 0.004) for x, y, z in front[::-1]])
    look(loft(rows), "#5d5f5c", "worn", 0.55, 0.65, tile=0.25)
    look(tube([(0, 0.2, -0.012), (0, 0.3, -0.008), (0, 0.4, 0.0), (0, 0.5, 0.0)], [0.006, 0.018, 0.021, 0.0195], 12, steps=2), "#5d5f5c", "worn", 0.5, 0.65, tile=0.2)
    wood(tube([(0, 0.44, 0), (0, 0.7, 0), (0, 0.98, 0)], [0.0165, 0.0175, 0.016], 10, steps=2), "#8a6238")
    for x in (-1, 1):
        wood(tube([(0, 0.95, 0), (x * 0.03, 0.995, 0), (x * 0.052, 1.05, 0), (x * 0.054, 1.115, 0)], [0.0135, 0.0105, 0.009, 0.0095], 8, steps=3), "#8a6238")
    wood(place(lathe([[0, -0.066], [0.013, -0.066], [0.0155, 0], [0.013, 0.066], [0, 0.066]], sides=12), [0, 1.112, 0], [0, 0, 90]), "#8a6238")


@thing("Coil of rope on a hook")
def rope_coil(): # Hangs flat against the wall at z = 0, 0.26 m across, its middle at the origin.
    rng = random.Random(7)
    line = []
    for i in range(5 * 14):
        a = math.tau * i / 14
        r = 0.108 + rng.uniform(-0.006, 0.006)
        line.append((r * math.cos(a), (r + 0.01 * max(0, -math.sin(a))) * math.sin(a), 0.014 + 0.01 * (i // 14 % 3) + rng.uniform(-0.002, 0.002)))
    look(tube(line, 0.0065, 6, steps=1), "#9a8157", "cloth", 0.95, tile=0.08)
    for i in range(3):
        look(ring(0.021, 0.0062, [-0.009 + i * 0.009, 0.1, 0.022], [0, 0, 86 + i * 4], 12, 5), "#a88d60", "cloth", 0.95, tile=0.08)


@thing("Guard's peaked cap", navy="#22304a", green="#26332f")
def guard_cap(): # Its band is at the origin, its peak to +z.
    look(lathe([[0.088, 0.0], [0.092, 0.002], [0.0925, 0.036], [0.089, 0.038]], sides=28), "#141617", "cloth", 0.8)
    crown = loft([oval(w, d, y, 28, 1.0, (0, z)) for y, w, d, z in ((0.036, 0.0905, 0.0905, 0), (0.05, 0.106, 0.108, 0.002), (0.068, 0.124, 0.127, 0.005), (0.077, 0.127, 0.13, 0.006), (0.084, 0.12, 0.123, 0.005), (0.088, 0.09, 0.092, 0.003), (0.084, 0.03, 0.03, 0))])
    bend(crown, lambda x, y, z: [x, y + 0.16 * max(0.0, z) * max(0, (y - 0.04) / 0.05), z])
    look(crown, T, "cloth", 0.88)
    look(place(ring(0.126, 0.0022, [0, 0, 0], sides=28, around=4), [0, 0.085, 0.006], [-9, 0, 0]), T, "cloth", 0.8)
    rows = []
    for t, drop in ((0, 0.0), (0.35, 0.006), (0.7, 0.016), (1, 0.03)):
        row = [((0.0915 + 0.052 * t * math.cos(a) ** 0.8) * math.sin(a), 0.008 - drop, (0.0915 + 0.052 * t * math.cos(a) ** 0.8) * math.cos(a)) for a in (-1.2 + 2.4 * i / 14 for i in range(15))]
        rows.append(row + [(x, y - 0.0025, z) for x, y, z in row[::-1]])
    look(loft(rows), "#101112", "leather", 0.2, tile=0.3)
    brass(tube([(0.094 * math.sin(a), 0.012, 0.094 * math.cos(a)) for a in (-1.25 + 2.5 * i / 10 for i in range(11))], 0.0028, 5, steps=1))
    brass(place(slab([(0, 0.017), (0.007, 0.009), (0.015, 0.008), (0.012, -0.003), (0.008, -0.013), (0, -0.018), (-0.008, -0.013), (-0.012, -0.003), (-0.015, 0.008), (-0.007, 0.009)][::-1], 0.004, round=0.001, steps=1), [0, 0.066, 0.121], [12, 0, 0]))


@thing("Rowboat with its oars in")
def rowboat(): # 3.5 m long along x, its bow at +x, 1.1 m wide. The seats are at 0.28.
    paint = dict(cloth="paint", rough=0.75, tile=0.6)
    along = [(-1.46, 0.4, 0.25, 0.03, 0.4), (-1.0, 0.5, 0.33, 0.012, 0.385), (-0.4, 0.545, 0.37, 0.002, 0.38), (0.2, 0.545, 0.36, 0.0, 0.385), (0.8, 0.48, 0.27, 0.008, 0.405), (1.3, 0.35, 0.15, 0.03, 0.44), (1.7, 0.18, 0.055, 0.075, 0.485), (1.98, 0.022, 0.012, 0.16, 0.53)]

    def hull(inset: float) -> list:
        rows = []
        for x, top, bottom, low, high in along:
            row = []
            for t in (0, 0.32, 0.34, 0.65, 0.67, 1.0): # The planks lap over each other.
                lap = 0.011 if t in (0.34, 0.67) else 0.0
                row.append((max(0.004, top + (bottom - top) * t ** 1.7 + lap - inset), high + (low - high) * t + inset * (t == 1.0)))
            rows.append([(x, y, z) for z, y in row] + [(x, y, -z) for z, y in row[::-1]])
        return rows
    outer, inner = hull(0.0), hull(0.016)
    sheet = loft([[(x, y, z) for x, y, z in a + b[::-1]] for a, b in zip(outer, inner)])
    look(sheet, "#3f4c44", **paint)
    for side in (-1, 1):
        look(tube([(x, high + 0.004, side * top) for x, top, _, _, high in along], 0.018, 6, steps=2), "#6d5a42", "wood", 0.7)
    look(slab([(z, y) for x, y, z in outer[0]][::-1], 0.03, [-1.45, 0, 0], turn=[0, 90, 0], steps=1), "#3f4c44", **paint)
    look(tube([(1.99, 0.55, 0), (1.985, 0.3, 0), (1.95, 0.13, 0), (1.7, 0.05, 0), (1.2, 0.012, 0)], [0.02, 0.02, 0.02, 0.016, 0.012], 6, steps=2), "#5a4a38", "wood", 0.75)
    for x, half in ((-1.2, 0.44), (-0.45, 0.5), (0.45, 0.49), (1.35, 0.3)):
        wood(box([0.23, 0.026, half * 2], [x, 0.268, 0], 0.005, 1), "#7a6448", 0.75, 0.4)
    for z in (-0.2, -0.07, 0.07, 0.2):
        wood(box([2.3, 0.014, 0.115], [-0.15, 0.022, z], 0.003, 1), "#5a4c3a", 0.85, 0.5)
    for x in (-1.0, -0.7, -0.1, 0.2, 0.75, 1.05):
        near = min(along, key=lambda a: abs(a[0] - x))
        for side in (-1, 1):
            wood(tube([(x, near[4] - 0.02, side * (near[1] - 0.045)), (x, 0.22, side * (near[1] * 0.96 - 0.075)), (x, 0.045, side * (near[2] * 0.9 - 0.06))], 0.011, 4, steps=2), "#5a4c3a", 0.8)
    for z, tilt in ((0.24, 5), (-0.27, -4)):
        oar = tube([(-1.05, 0, 0), (-0.86, 0, 0), (-0.8, 0, 0), (0.6, 0, 0), (0.72, 0, 0)], [0.015, 0.016, 0.022, 0.02, 0.018], 8, steps=1)
        blade = slab([(0.66, -0.018), (0.85, -0.05), (1.22, -0.066), (1.27, -0.05), (1.27, 0.05), (1.22, 0.066), (0.85, 0.05), (0.66, 0.018)], 0.012, turn=[90, 0, 0], steps=1)
        for piece in (oar, blade):
            wood(place(piece, [0, 0.318, z], [0, tilt, 0]), "#9a8158", 0.65, 0.35)
    for x, z in ((0.0, 0.565), (0.0, -0.565)):
        look(tube([(x - 0.035, 0.45, z), (x - 0.03, 0.415, z), (x, 0.4, z), (x + 0.03, 0.415, z), (x + 0.035, 0.45, z)], 0.006, 6, steps=2), STEEL, "worn", 0.5, 0.7)
    rope = [((0.1 + 0.004 * (i % 5)) * math.cos(i * 0.55) + 1.35, 0.3 + 0.0022 * i, (0.1 + 0.004 * (i % 5)) * math.sin(i * 0.55)) for i in range(40)]
    look(tube(rope, 0.007, 5, steps=1), "#9a8157", "cloth", 0.95, tile=0.08)


def _lump(size: list, at: list, seed: int, cuts: int = 1):
    """A broken stone, with flat faces."""
    import bmesh
    rng = random.Random(seed)
    edit = bmesh.new()
    for _ in range(9 + 5 * cuts):
        a, h = rng.uniform(0, math.tau), rng.uniform(-1, 1)
        r = math.sqrt(1 - h * h) * rng.uniform(0.85, 1.1)
        edit.verts.new((r * math.cos(a) * size[0] / 2, h * size[1] / 2, r * math.sin(a) * size[2] / 2))
    whole = bmesh.ops.convex_hull(edit, input=edit.verts)
    bmesh.ops.delete(edit, geom=list({*whole["geom_interior"], *whole["geom_unused"]}), context="VERTS")
    points, faces = [tuple(v.co) for v in edit.verts], []
    edit.verts.index_update()
    for face in edit.faces:
        middle, line = face.calc_center_median(), [v.index for v in face.verts]
        faces.append(line if face.normal.dot(middle) > 0 else line[::-1])
    edit.free()
    return place(kit.mesh(points, faces, smooth=24), at, [rng.uniform(0, 360) for _ in range(3)])


@thing("Heap of coal")
def coal_heap(): # 2.4 by 0.8 by 2.2, highest toward -z.
    rng = random.Random(5)

    def high(x, z):
        return max(0.0, 0.78 * (1 - (max(0, z + 0.65) / 1.75) ** 1.3) * (1 - 0.35 * abs(x / 1.2) ** 2))
    cells = 24
    points = [(-1.2 + 2.4 * i / cells, 0.0, -1.12 + 2.2 * k / cells) for k in range(cells + 1) for i in range(cells + 1)]
    points = [(x, max(0.0, high(x, z) - 0.06) + rng.uniform(0, 0.085), z) for x, y, z in ((x + rng.uniform(-0.035, 0.035) * (abs(x) < 1.15), y, z + rng.uniform(-0.035, 0.035)) for x, y, z in points)]
    look(kit.mesh(points, [(k * (cells + 1) + i, (k + 1) * (cells + 1) + i, (k + 1) * (cells + 1) + i + 1, k * (cells + 1) + i + 1) for k in range(cells) for i in range(cells)], smooth=5), "#191a1d", "plaster", 0.4, 0.1)
    for i in range(140):
        x, z = rng.uniform(-1.1, 1.1), rng.uniform(-1.0, 1.2)
        big = rng.choice((0.16, 0.2, 0.24, 0.28, 0.34)) * (1.0 if high(x, z) > 0.12 else 0.5)
        look(_lump([big, big * 0.8, big * 0.9], [x, high(x, z) - big * 0.1, z], i, 0), rng.choice(("#17181a", "#1f2024", "#121315")), "plaster", 0.3, 0.1, tile=0.3)


@thing("Boulders")
def boulders(): # Three, the big one 1.3 by 0.6 by 1.0 at the origin.
    for size, at, seed in (([1.3, 0.85, 1.0], [0, 0.22, 0], 3), ([0.8, 0.66, 0.85], [0.78, 0.17, 0.3], 11), ([0.5, 0.36, 0.46], [-0.72, 0.1, 0.48], 23)):
        stone = finer(ball(0.5, sides=16), 1)
        rough_up(stone, 0.13, 0.42, seed)
        rng = random.Random(seed)
        for _ in range(9): # Broken along flat faces.
            a, h = rng.uniform(0, math.tau), rng.uniform(-0.3, 1)
            r, deep = math.sqrt(1 - h * h), rng.uniform(0.36, 0.44)
            way = kit.Vector((r * math.cos(a), h, r * math.sin(a)))
            for v in stone.data.vertices:
                over = v.co.dot(way) - deep
                if over > 0:
                    v.co -= way * over * 0.88
        rough_up(stone, 0.022, 0.07, seed + 1)
        place(stone, scale=size)
        look(place(thin(stone, 640), at, [0, seed * 40, 0]), "#6f695c", "plaster", 0.95, tile=0.4)


@thing("Rocking horse")
def rocking_horse(): # Faces -z. Its saddle is at 0.74 and its rockers touch the floor.
    coat_ = "#98928a"
    body = melt([ball([0.125, 0.145, 0.3], [0, 0.575, 0.03], sides=20), ball([0.12, 0.15, 0.14], [0, 0.59, -0.2], sides=18), ball([0.128, 0.15, 0.15], [0, 0.6, 0.23], sides=18),
                 tube([(0, 0.6, -0.2), (0, 0.76, -0.31), (0, 0.9, -0.37), (0, 0.99, -0.4)], [0.115, 0.085, 0.063, 0.058], 14, steps=3),
                 tube([(0, 1.0, -0.385), (0, 0.985, -0.46), (0, 0.935, -0.545), (0, 0.905, -0.59)], [0.062, 0.057, 0.04, 0.034], 14, steps=3), ball([0.036, 0.034, 0.032], [0, 0.905, -0.592], sides=12),
                 *[tube([(x * 0.075, 0.53, z), (x * 0.115, 0.4, z * 1.18), (x * 0.135, 0.26, z * 1.1 + 0.02), (x * 0.158, 0.11, z * 1.5)], [0.066, 0.046, 0.028, 0.026], 10, steps=3) for x in (-1, 1) for z in (-0.22, 0.25)],
                 *[place(ball([0.013, 0.036, 0.01], sides=8), [x * 0.036, 1.068, -0.362], [-10, 0, x * -12]) for x in (-1, 1)]], 0.0105, 1500, 5)
    look(body, coat_, "paint", 0.45, tile=0.4)
    for x in (-1, 1):
        for z in (-0.33, 0.375):
            look(tube([(x * 0.156, 0.15, z), (x * 0.159, 0.115, z * 1.005), (x * 0.162, 0.082, z * 1.01)], [0.0285, 0.032, 0.036], 10, steps=1), "#2a2320", "paint", 0.4)
        bow = [(x * 0.165, 0.03 + 1.15 * (1 - math.cos(a)), math.sin(a) * 1.15) for a in (-0.6 + 1.2 * i / 14 for i in range(15))]
        look(tube(bow, 0.024, 8, steps=1), "#8f2f22", "paint", 0.4, tile=0.3)
        brass(ball([0.007, 0.011, 0.011], [x * 0.051, 0.985, -0.462], sides=10), "#0f0e0e")
        look(ball([0.0035, 0.006, 0.0055], [x * 0.0325, 0.913, -0.603], sides=6), "#4a3a34", rough=0.8)
        leather(tube([(x * 0.045, 0.94, -0.535), (x * 0.063, 0.99, -0.455), (x * 0.06, 1.045, -0.37)], 0.0058, 5, steps=2), "#5a2a20")
        leather(tube([(x * 0.048, 0.935, -0.54), (x * 0.078, 0.86, -0.38), (x * 0.07, 0.8, -0.2), (0, 0.79, -0.13)], 0.0048, 5, steps=4), "#5a2a20")
        brass(place(ring(0.0115, 0.0028, [0, 0, 0], sides=12, around=5), [x * 0.049, 0.935, -0.537], [0, 0, 90]))
        leather(tube([(x * 0.12, 0.69, 0.02), (x * 0.137, 0.58, 0.02), (x * 0.14, 0.48, 0.02)], 0.0065, 5, steps=2), "#4a2219")
        brass(tube([(x * 0.14, 0.48, 0.02), (x * 0.142, 0.45, -0.018), (x * 0.142, 0.405, -0.026), (x * 0.142, 0.405, 0.066), (x * 0.142, 0.45, 0.058)], 0.0045, 6, True, 1), STEEL)
    for z in (-0.52, 0.52):
        wood(tube([(-0.165, 0.175, z), (0.165, 0.175, z)], 0.016, 8, steps=1), "#8f2f22")
    leather(tube([(0, 0.948, -0.592), (0.044, 0.94, -0.54), (0.03, 0.905, -0.53), (-0.03, 0.905, -0.53), (-0.044, 0.94, -0.54)], 0.0052, 5, True, 2), "#5a2a20")
    seat = loft([[(w * math.cos(a), y + 0.042 * abs(q) ** 2.2 + 0.017 * math.sin(a) - drop * math.cos(a) ** 2, 0.03 + 0.17 * q) for a in (math.tau * i / 20 for i in range(20))] for q, w, y, drop in ((-1, 0.05, 0.725, 0.012), (-0.85, 0.096, 0.724, 0.05), (-0.4, 0.125, 0.722, 0.08), (0.1, 0.134, 0.722, 0.085), (0.6, 0.128, 0.724, 0.075), (0.9, 0.1, 0.727, 0.05), (1, 0.055, 0.73, 0.014))])
    leather(seat, "#7a2a2a", 0.42)
    rng = random.Random(3)
    for i in range(22): # The mane falls to both sides.
        t = i / 21
        x = -1 if i % 2 else 1
        y, z = 1.05 - 0.31 * t, -0.375 + 0.115 * t + 0.03 * math.sin(t * 3)
        look(tube([(x * 0.004, y + 0.018, z), (x * (0.045 + 0.03 * t), y - 0.005, z + 0.008), (x * (0.064 + 0.034 * t), y - 0.075, z + rng.uniform(-0.01, 0.02)), (x * (0.06 + 0.034 * t), y - 0.13, z + rng.uniform(-0.015, 0.03))], [0.012, 0.016, 0.0125, 0.003], 5, steps=2), "#2a2320", "cloth", 0.9, tile=0.08)
    for i in range(7):
        a = math.tau * i / 7
        look(tube([(0, 0.665, 0.35), (0.012 * math.cos(a), 0.66, 0.42), (0.03 * math.cos(a), 0.55 + 0.02 * math.sin(a), 0.48 + 0.02 * math.sin(a)), (0.02 * math.cos(a), 0.36 + 0.03 * math.sin(3 * a), 0.49 + 0.02 * math.sin(a))], [0.014, 0.017, 0.016, 0.004], 5, steps=2), "#2a2320", "cloth", 0.9, tile=0.08)


@thing("Canoe on two blocks")
def canoe(): # 4.6 m long along z.
    rows, inner = [], []
    for i in range(19):
        t = -1 + i / 9
        wide, low, top = 0.42 * max(0.0, 1 - abs(t) ** 2.3) ** 0.75 + 0.012, 0.05 + 0.22 * abs(t) ** 7, 0.42 + 0.17 * abs(t) ** 4
        z = 2.27 * math.copysign(abs(t) ** 0.93, t)
        for keep, less in ((rows, 0.0), (inner, 0.012)):
            half = [(max(0.004, wide * f - less), low + less * (g < 0.5) + (top - low) * g) for f, g in ((1.0, 1.0), (1.03, 0.72), (1.0, 0.42), (0.86, 0.17), (0.5, 0.03), (0.0, 0.0))]
            keep.append([(x, y, z) for x, y in half] + [(-x, y, z) for x, y in half[-2::-1]])
    look(loft([(a + b[::-1])[::-1] for a, b in zip(rows, inner)]), "#8f3a28", "paint", 0.4, tile=0.8)
    for side in (0, -1):
        wood(tube([(r[side][0], r[side][1] + 0.002, r[side][2]) for r in rows], 0.014, 6, steps=1), "#a07040", 0.4, 0.5)
    for z, half in ((-1.95, 0.13), (1.95, 0.13)):
        look(ring(0.012, 0.004, [0, 0.52, z * 1.08], [0, 0, 90], 10, 5), STEEL, rough=0.35, metal=0.8)
        near = min(rows, key=lambda r: abs(r[0][2] - z))
        a = abs(near[0][0])
        wood(slab([(-a, 0), (a, 0), (0.02, 0.24 if z > 0 else -0.24)] if z > 0 else [(-a, 0), (0.0, -0.24), (a, 0)], 0.014, [0, near[0][1] - 0.004, near[0][2]], turn=[90, 0, 0], steps=1), "#a07040", 0.4, 0.4)
    for z in (-1.0, 0.9):
        a = abs(min(rows, key=lambda r: abs(r[0][2] - z))[0][0]) - 0.012
        for k in (-0.1, 0.1):
            wood(box([a * 2, 0.022, 0.03], [0, 0.35, z + k], 0.005, 1), "#a07040", 0.45, 0.4)
        look(box([a * 1.7, 0.008, 0.18], [0, 0.361, z], 0.003, 1), "#c9a869", "cloth", 0.9, tile=0.06)
    wood(tube([(-0.41, 0.4, 0), (-0.2, 0.392, 0), (0.2, 0.392, 0), (0.41, 0.4, 0)], [0.016, 0.019, 0.019, 0.016], 8, steps=2), "#a07040", 0.45)
    for i in range(2, 17): # Ribs across the bottom.
        look(tube([(x * 0.985, y + 0.004, z) for x, y, z in inner[i][1:-1]], 0.0085, 4, steps=1, caps=False), "#b48a55", "wood", 0.55, tile=0.3)
    for z in (-1.1, 1.1):
        wood(box([0.9, 0.055, 0.09], [0, 0, z], 0.006, 1), "#5a4632", 0.8, 0.4)
    look(place(tube([(0, 0, -0.75), (0, 0, 0.2), (0, 0, 0.3)], [0.0145, 0.0145, 0.018], 8, steps=1), [0.1, 0.105, 0.2], [0, 6, 0]), "#c39a5c", "wood", 0.45, tile=0.3)
    look(place(slab([(-0.02, 0), (0.02, 0), (0.07, 0.12), (0.085, 0.4), (0.05, 0.52), (-0.05, 0.52), (-0.085, 0.4), (-0.07, 0.12)], 0.012, turn=[90, 0, 0], steps=1), [0.128, 0.105, 0.47], [0, 6, 0]), "#c39a5c", "wood", 0.45, tile=0.3)


def _lost_glove(cloth: str):
    def glove(): # A left one, lying on its palm with its fingers to -z, 0.2 m long.
        finds.glove(False, cloth)
        for part in [o for o in bpy.context.scene.objects if o.get("open")]:
            place(part, [0, 0.016, 0.1], [-90, 0, 0])
    return glove


for _name, _cloth, _tint in [("kid", "leather", "#5a2a1c"), ("wool", "wool", "#23262c"), ("chamois", "leather", "#8a7a5c"), ("child", "knit", "#3c4a34"), ("cotton", "cloth", "#d8cfbc")]:
    things["glove_" + _name] = (_lost_glove(_cloth), "Lost left glove", _tint)


# Food and drink.

@thing("Enamel mug", white="#dcd8ca", blue="#36506a", green="#40594a")
def mug():
    glaze = dict(cloth="enamel", rough=0.2, tile=0.2)
    look(lathe([[0, 0.003], [0.033, 0.003], [0.035, 0.0], [0.037, 0.003], [0.0385, 0.012], [0.0385, 0.082], [0.0375, 0.082], [0.0372, 0.014], [0.033, 0.007], [0, 0.007]], sides=18), T, **glaze)
    look(ring(0.0385, 0.0018, [0, 0.0825, 0], sides=18, around=4), "#1f2a3a", rough=0.25)
    look(place(tube([(0.036, 0.068, 0), (0.054, 0.07, 0), (0.0635, 0.052, 0), (0.058, 0.03, 0), (0.037, 0.02, 0)], 0.004, 6, steps=2)), T, **glaze)
    look(lathe([[0.0365, 0.055], [0, 0.0555]], sides=18), "#1c100a", rough=0.1)


@thing("Enamel plate")
def plate():
    look(lathe([[0, 0.003], [0.062, 0.003], [0.066, 0.0], [0.072, 0.001], [0.088, 0.014], [0.116, 0.02], [0.1165, 0.0215], [0.088, 0.017], [0.07, 0.006], [0, 0.005]], sides=32), "#dcd8ca", "enamel", 0.2, tile=0.2)
    look(ring(0.1165, 0.0017, [0, 0.0208, 0], sides=32, around=4), "#1f2a3a", rough=0.25)


@thing("Mess tray with a meal ticked off")
def mess_tray():
    tin = dict(cloth="worn", rough=0.32, metal=0.75, tile=0.2)
    base = slab(curve([(-0.17, -0.12), (0.17, -0.12), (0.17, 0.12), (-0.17, 0.12)], 1), 0.006, round=0.002, steps=1)
    look(place(base, [0, 0.003, 0], [-90, 0, 0]), "#9ba29c", **tin)
    for x, z, w, d in ((-0.08, 0.045, 0.145, 0.125), (0.08, 0.05, 0.145, 0.11), (-0.105, -0.065, 0.1, 0.085), (0.0, -0.065, 0.09, 0.085), (0.108, -0.06, 0.1, 0.095)):
        rim = curve([(x - w / 2, z - d / 2), (x + w / 2, z - d / 2), (x + w / 2, z + d / 2), (x - w / 2, z + d / 2)], 3)
        look(tube([(p, 0.007, q) for p, q in rim], 0.0035, 5, True, 1), "#aab1ab", **tin)
    look(tube([(p, 0.007, q) for p, q in [(-0.17, -0.12), (0.17, -0.12), (0.17, 0.12), (-0.17, 0.12)]], 0.0045, 6, True, 1), "#aab1ab", **tin)
    look(place(tube([(0, 0, 0), (0, 0.001, 0.05), (0, 0.004, 0.09)], [0.0035, 0.0025, 0.0035], 6, steps=2), [0.13, 0.013, 0.0]), "#b9bfba", **tin)
    look(place(ball([0.014, 0.003, 0.02], sides=12), [0.13, 0.016, 0.105]), "#b9bfba", **tin)


@thing("Loaf of bread on its board")
def loaf(): # On a board 0.4 by 0.2.
    wood(box([0.4, 0.018, 0.2], [0, 0, 0], 0.006, 1), "#6d4b2c", 0.6)
    crust = cushion([0.26, 0.11, 0.125], [0.02, 0.018, 0], 0.75, cuts=6)
    bend(crust, lambda x, y, z: [x, y - 0.008 * max(0.0, math.cos((x - 0.02 + 0.35 * z) * math.tau / 0.062)) ** 6 * max(0, (y - 0.08) / 0.05), z])
    look(crust, "#a8692f", "plaster", 0.8, tile=0.15)
    look(place(cylinder(0.052, 0.014, round=0.005, sides=22), [-0.145, 0.0265, 0.01], [0, 20, 8], [0.85, 1, 1.1]), "#dcc08c", "plaster", 0.9)
    look(ball([0.056, 0.0065, 0.056], [-0.145, 0.025, 0.01], sides=18), "#a8692f", "plaster", 0.8)


@thing("Tin of crackers")
def cracker_tin():
    tin = dict(cloth="worn", rough=0.4, metal=0.35, tile=0.3)
    look(box([0.164, 0.165, 0.164], [0, 0.002, 0], 0.012, 2), "#7f8462", **tin)
    for y in (0.004, 0.163):
        rim = curve([(-0.083, -0.083), (0.083, -0.083), (0.083, 0.083), (-0.083, 0.083)], 1)
        look(tube([(x, y, z) for x, z in rim], 0.0032, 5, True, 1), "#949a78", **tin)
    look(cylinder(0.052, 0.006, [0, 0.166, 0], 0.002, 22), "#949a78", **tin)
    look(ring(0.052, 0.0025, [0, 0.169, 0], sides=22, around=4), "#7f8462", **tin)
    for turn in (0, 90, 180, 270):
        look(place(box([0.12, 0.075, 0.0016], [0, 0, 0], 0.0005, 1), [0.0825 * math.sin(math.radians(turn)), 0.047, 0.0825 * math.cos(math.radians(turn))], [0, turn, 0]), "#c9a22f", "paint", 0.5)
        look(place(box([0.095, 0.007, 0.0016], [0, 0, 0], 0, 1), [0.0833 * math.sin(math.radians(turn)), 0.097, 0.0833 * math.cos(math.radians(turn))], [0, turn, 0]), "#24261c", rough=0.6)
        for i in range(3):
            look(place(box([0.075 - 0.013 * i, 0.0035, 0.0016], [0, 0, 0], 0, 1), [0.0833 * math.sin(math.radians(turn)), 0.082 - i * 0.011, 0.0833 * math.cos(math.radians(turn))], [0, turn, 0]), "#24261c", rough=0.6)


@thing("Ration carton", kraft="#9a7a50", olive="#777d5e")
def ration(): # 0.25 wide, 0.24 high, 0.4 deep, as they stand on the shelter's racks.
    card = dict(cloth="card", rough=0.9, tile=0.25)
    look(rough_up(finer(box([0.246, 0.236, 0.396], [0, 0, 0], 0.004, 1), 1), 0.0025, 0.12, 3), T, **card)
    for side in (-1, 1): # Flaps, with the gap between them taped over.
        look(place(box([0.121, 0.0032, 0.396], [0, 0, 0], 0.0012, 1), [side * 0.0615, 0.2355, 0], [0, 0, side * -0.8]), "t1.08", **card)
    look(box([0.05, 0.0015, 0.402], [0, 0.2395, 0], 0, 1), "#b89a62", "paint", 0.45)
    for z in (-0.2, 0.2):
        look(box([0.05, 0.062, 0.0015], [0, 0.178, z], 0, 1), "#b89a62", "paint", 0.45)
        turn = 0 if z > 0 else 180
        look(place(box([0.15, 0.075, 0.001], [0, 0, 0], 0, 1), [0, 0.07, z * 1.0015], [0, turn, 0]), "#d9d0ac", "card", 0.85)
        for i, (w, h) in enumerate(((0.12, 0.013), (0.1, 0.004), (0.11, 0.004), (0.07, 0.004))):
            look(place(box([w, h, 0.001], [0, 0, 0], 0, 1), [0, 0.118 - i * 0.012 - (i > 0) * 0.002, z * 1.004], [0, turn, 0]), "#2c2a20", rough=0.7)
    for side in (-1, 1):
        look(place(ring(0.03, 0.0035, [0, 0, 0], sides=18, around=3), [side * 0.1238, 0.13, 0.0], [0, 0, 90]), "#2c2a20", rough=0.7)


@thing("Tin of hard candy")
def candy_tin():
    tin = dict(cloth="enamel", rough=0.32, metal=0.2, tile=0.2)
    look(lathe([[0, 0.002], [0.076, 0.002], [0.079, 0.0], [0.0815, 0.003], [0.0805, 0.007], [0.0805, 0.112], [0.0825, 0.116], [0.081, 0.12], [0.078, 0.117], [0.0775, 0.02], [0, 0.018]], sides=24), "#d2a22c", **tin)
    for y in (0.03, 0.09):
        look(ring(0.081, 0.0014, [0, y, 0], sides=24, around=3), "#8a2c1e", rough=0.35)
    dice = random.Random(4)
    look(lathe([[0.077, 0.072], [0, 0.08]], sides=16), "#8a7420", rough=0.6)
    for i in range(24):
        a, r = i * 2.39996, 0.066 * math.sqrt((i + 0.5) / 24)
        color = ["#e3b32c", "#d9c22e", "#c9641f", "#b83224"][dice.randrange(4)]
        at, spin = [r * math.cos(a), 0.0815 + 0.012 * dice.random() + 0.012 * (1 - r / 0.066), r * math.sin(a)], [dice.uniform(-25, 25), dice.uniform(0, 360), dice.uniform(-25, 25)]
        look(place(ball([0.0125, 0.0085, 0.0095], sides=6), at, spin), color, rough=0.12)
    lid = lathe([[0, 0.012], [0.08, 0.012], [0.083, 0.009], [0.083, 0.0], [0.0815, 0.0], [0.0815, 0.0]][::-1], sides=24)
    look(place(lid, [0.102, 0.052, 0.03], [0, 20, -62]), "#d2a22c", **tin)


@thing("Stacks of paper cups")
def paper_cups(): # A stack of 0.24 m and one of 0.17 m beside it, at [0.09, 0, 0.02].
    paper = dict(cloth="card", rough=0.75, tile=0.15)
    for x, z, count, tilt in ((0, 0, 14, 0.5), (0.09, 0.02, 8, -0.8)):
        made = [lathe([[0, 0.004], [0.026, 0.004], [0.0265, 0.0], [0.0285, 0.0], [0.0345, 0.082], [0.036, 0.084], [0.0365, 0.0865], [0.034, 0.087]], sides=16)]
        for i in range(1, count):
            made.append(lathe([[0.0343, 0.0765], [0.0365, 0.0865], [0.0338, 0.087]], [0, i * 0.0112, 0], 16))
        made.append(lathe([[0.0338, 0.087], [0.0275, 0.012], [0, 0.012]], [0, (count - 1) * 0.0112, 0], 16))
        for part in made:
            bend(part, lambda px, y, pz: [px + math.sin(y * 40) * 0.0012 + y * tilt * 0.012, y, pz])
            place(part, [x, 0, z])
        look(made, "#e0d9c4", **paper)
        look(ring(0.0328, 0.0012, [x, 0.052, z], sides=16, around=3), "#36506a", rough=0.7)


BOTTLES = {"amber": "#5a3012", "green": "#2a5042", "white": "#d3cfbe", "red": "#8a2f2a"}


@thing("Medicine bottle", **BOTTLES)
def medicine(): # 0.16 m high.
    look(lathe([[0, 0.003], [0.026, 0.003], [0.028, 0.0], [0.0305, 0.003], [0.0315, 0.008], [0.0315, 0.098], [0.029, 0.108], [0.018, 0.12], [0.0135, 0.125], [0.0135, 0.134]], sides=18), T, "glaze", 0.1)
    look(lathe([[0.0165, 0.13], [0.0172, 0.132], [0.0172, 0.155], [0.0158, 0.159], [0, 0.16]], sides=16), "#1d1b19", rough=0.4)
    label = [(0.0327 * math.sin(a), 0, 0.0327 * math.cos(a)) for a in (-1.5 + 3 * i / 9 for i in range(10))]
    points = [(x, y, z) for y in (0.026, 0.09) for x, _y, z in label]
    look(kit.mesh(points, [(i, i + 1, i + 11, i + 10) for i in range(9)], smooth=80), "#ddd3b4", "card", 0.8)
    for y, h, w in ((0.077, 0.006, 0.6), (0.066, 0.0025, 0.75), (0.059, 0.0025, 0.7), (0.052, 0.0025, 0.5), (0.034, 0.008, 0.3)):
        line = [(0.0333 * math.sin(a), 0, 0.0333 * math.cos(a)) for a in (-w + 2 * w * i / 4 for i in range(5))]
        look(kit.mesh([(x, q, z) for q in (y, y + h) for x, _y, z in line], [(i, i + 1, i + 6, i + 5) for i in range(4)], smooth=80), "#7a2a22" if h > 0.004 else "#4a4034", rough=0.7)


# Barrels, crates and cans.

@thing("Packing crate", pine="#8f7146", dark="#5f4a30")
def crate(): # 0.6 wide, 0.48 high, 0.7 deep.
    dice = random.Random(8)
    plank = lambda size, at, turn=(0, 0, 0): wood(box(size, at, 0, 1, turn), dice.choice(["t", "t0.88", "t1.12", "t0.95"]), 0.85, 0.35)
    wood(box([0.55, 0.45, 0.65], [0, 0.015, 0], 0, 1), "t0.35", 0.95)
    for i in range(4):
        for side in (-1, 1):
            plank([0.594, 0.106, 0.016], [0, 0.004 + i * 0.1195, side * 0.332])
            plank([0.016, 0.106, 0.652], [side * 0.283, 0.004 + i * 0.1195, 0])
    for i in range(5):
        plank([0.594, 0.016, 0.131], [0, 0.462, -0.277 + i * 0.1385], (0, dice.uniform(-0.6, 0.6), 0))
    for side in (-1, 1):
        for x in (-0.262, 0.262):
            plank([0.07, 0.472, 0.018], [x, 0.002, side * 0.349])
        plank([0.018, 0.07, 0.56], [side * 0.3, 0.02, 0])
        plank([0.018, 0.07, 0.56], [side * 0.3, 0.385, 0])
        rope = tube([(side * 0.31, 0.27, -0.075), (side * 0.336, 0.225, -0.05), (side * 0.34, 0.21, 0), (side * 0.336, 0.225, 0.05), (side * 0.31, 0.27, 0.075)], 0.008, 5, steps=1)
        look(rope, "#a08a5c", "rope", 0.95, tile=0.03)
        for x in (-0.262, 0.262):
            for y in (0.055, 0.175, 0.295, 0.415):
                look(place(lathe([[0.0065, 0], [0, 0.003]], sides=5), [x, y, side * 0.358], [side * 90, 0, 0]), "#4a4642", "worn", 0.5, 0.7)


@thing("Barrel", oak="#5a4029")
def barrel(): # 0.6 across and 0.84 high.
    sides = 32
    rows = []
    for y, r in ((0.0, 0.232), (0.012, 0.24), (0.14, 0.272), (0.3, 0.293), (0.42, 0.298), (0.54, 0.293), (0.7, 0.272), (0.828, 0.24), (0.84, 0.236)):
        rows.append([(math.cos(math.tau * i / sides) * (r - 0.005 * (i % 2)), y, math.sin(math.tau * i / sides) * (r - 0.005 * (i % 2))) for i in range(sides)])
    body = loft(rows, caps=False, smooth=22)
    wood(body, T, 0.75, 0.4)
    wood(lathe([[0.238, 0.84], [0.224, 0.84], [0.224, 0.812]], sides=24), "t0.7", 0.85) # The lip stands above the lid.
    for y in (0.808, 0.004):
        wood(cylinder(0.2265, 0.014, [0, y, 0], 0, 28), "t0.92", 0.8, 0.4)
        for z in (-0.135, -0.045, 0.045, 0.135): # Between the boards.
            half = math.sqrt(0.224 ** 2 - z ** 2)
            look(box([half * 2, 0.0152, 0.004], [0, y - 0.0006, z], 0, 1), "#2a1d12", rough=0.9)
    for y, r0, r1 in ((0.055, 0.2535, 0.2605), (0.23, 0.2845, 0.289), (0.565, 0.2925, 0.2885), (0.745, 0.2645, 0.257)):
        look(lathe([[r0, 0], [r0 + 0.0045, 0.0], [r1 + 0.0045, 0.042], [r1, 0.042]], [0, y, 0], 32), "#57514b", "worn", 0.5, 0.7)
    look(lathe([[0.026, 0], [0.024, 0.012], [0, 0.013]], [0, 0.42, 0.296], 10, [90, 0, 0]), "#7a5a38", "wood", 0.8)


@thing("Can with a spout", red="#7a2018", green="#26382f", iron="#57514b", ochre="#8f7a3c")
def can(): # 0.15 across and 0.26 high.
    tin = dict(cloth="worn", rough=0.45, metal=0.3, tile=0.25)
    look(lathe([[0, 0.004], [0.068, 0.004], [0.072, 0.0], [0.075, 0.003], [0.0735, 0.008], [0.0735, 0.196], [0.075, 0.2], [0.0725, 0.204], [0.05, 0.218], [0.024, 0.227], [0.022, 0.232]], sides=16), T, **tin)
    look(lathe([[0.0235, 0.229], [0.025, 0.231], [0.025, 0.25], [0.022, 0.254], [0, 0.255]], sides=10), "#a08a50", "worn", 0.35, 0.8)
    look(tube([(-0.048, 0.217, 0), (-0.05, 0.25, 0), (-0.035, 0.262, 0), (0.035, 0.262, 0), (0.05, 0.25, 0), (0.048, 0.217, 0)], 0.0028, 4, steps=1), STEEL, "worn", 0.4, 0.8)
    label = [(0.0752 * math.sin(a), 0, 0.0752 * math.cos(a)) for a in (-1.1 + 2.2 * i / 8 for i in range(9))]
    look(kit.mesh([(x, y, z) for y in (0.05, 0.15) for x, _y, z in label], [(i, i + 1, i + 10, i + 9) for i in range(8)], smooth=80), "#c9bc98", "card", 0.8)
    line = [(0.0757 * math.sin(a), 0, 0.0757 * math.cos(a)) for a in (-0.8 + 1.6 * i / 6 for i in range(7))]
    for y, h in ((0.118, 0.014), (0.1, 0.004), (0.088, 0.004)):
        look(kit.mesh([(x, q, z) for q in (y, y + h) for x, _y, z in line], [(i, i + 1, i + 8, i + 7) for i in range(6)], smooth=80), "#3a2c20", rough=0.8)


# Worn.

@thing("Pair of rubber boots", black="#1b1c1c")
def boots(): # Toes to +z, 0.3 m high.
    for side in (-1, 1):
        shaft = loft([oval(w, d, y, 18, 1.0, (side * 0.068, z), 0.02, 3, y * 30) for y, w, d, z in [(0.035, 0.043, 0.058, -0.045), (0.08, 0.041, 0.052, -0.045), (0.12, 0.044, 0.05, -0.047), (0.2, 0.05, 0.057, -0.05), (0.29, 0.053, 0.061, -0.052)]])
        foot = loft([oval(w, d, y, 18, 0.9, (side * 0.068, z)) for y, w, d, z in [(0.012, 0.042, 0.128, 0.022), (0.03, 0.045, 0.13, 0.022), (0.055, 0.042, 0.118, 0.012), (0.08, 0.034, 0.088, -0.014), (0.1, 0.02, 0.05, -0.04)]])
        look(melt([shaft, foot], 0.0075, 330, 3), T, "plain", 0.38)
        look(place(slab(curve([(-0.036, -0.128), (0.034, -0.128), (0.036, -0.05), (0.045, 0.03), (0.04, 0.1), (0.0, 0.13), (-0.04, 0.1), (-0.045, 0.03), (-0.036, -0.05)], 2), 0.018, round=0.003, steps=1), [side * 0.068, 0.009, 0.02], [90, 0, 0]), "#121313", rough=0.75)
        look(tube([(p[0], 0.288, p[2]) for p in oval(0.0535, 0.0615, 0, 16, 1.0, (side * 0.068, -0.052))], 0.0045, 5, True, 1), "#262828", rough=0.4)
        look(lathe([[0.05, 0.0], [0, 0.001]], [side * 0.068, 0.279, -0.052], 14), "#0a0a0a", rough=1.0)


@thing("Top hat", black="#1d1a1b")
def top_hat(): # Stands on its brim.
    brim = lathe([[0.094, 0.004], [0.12, 0.003], [0.142, 0.006], [0.15, 0.0105], [0.151, 0.0135], [0.148, 0.0135], [0.14, 0.0095], [0.12, 0.0065], [0.098, 0.0075], [0.0935, 0.012], [0.0905, 0.05], [0.0905, 0.08], [0.0965, 0.122], [0.0985, 0.13], [0.0955, 0.1335], [0.06, 0.132], [0, 0.1315]], sides=30, sharp=50)
    look(bend(brim, lambda x, y, z: [x * 0.93, y + max(0, abs(x) - 0.1) * 0.36 * (y < 0.03), z * 1.06]), T, "velvet", 0.38, tile=0.2)
    band = lathe([[0.0935, 0.011], [0.0945, 0.012], [0.0925, 0.036], [0.0915, 0.037]], sides=30)
    look(bend(band, lambda x, y, z: [x * 0.935, y, z * 1.065]), "#6b2018", "cloth", 0.55, tile=0.05)
    look(place(box([0.012, 0.024, 0.022], [0, 0, 0], 0.004, 1), [-0.09, 0.012, 0]), "#6b2018", "cloth", 0.55, tile=0.05)


# Cloth and sacks.

@thing("Sack of coins, tied at the neck", pale="#b8a57c", dark="#a08c62")
def money_bag(): # 0.32 across and 0.33 high.
    sides = 26
    rows = []
    for k, (y, r, wave) in enumerate([(0.0, 0.1, 0), (0.006, 0.132, 0.02), (0.035, 0.158, 0.03), (0.09, 0.162, 0.03), (0.15, 0.142, 0.04), (0.2, 0.108, 0.07), (0.235, 0.066, 0.12), (0.25, 0.039, 0.16), (0.262, 0.036, 0.16), (0.278, 0.052, 0.2), (0.305, 0.074, 0.22), (0.326, 0.08, 0.24)]):
        rows.append([(math.cos(a) * r * (1 + wave * math.sin(a * 9 + k * 0.22) + 0.045 * math.sin(a * 2 + 1)), y + (0.012 * math.sin(a * 4) if y > 0.3 else 0), math.sin(a) * r * (1 + wave * math.sin(a * 9 + k * 0.22) + 0.045 * math.sin(a * 2 + 1))) for a in (math.tau * i / sides for i in range(sides))])
    top = rows[-1]
    rows += [[(x * 0.86, y - 0.004, z * 0.86) for x, y, z in top], [(x * 0.42, y - 0.06, z * 0.42) for x, y, z in top]]
    bag = loft(rows, smooth=75)
    look(rough_up(bag, 0.005, 0.06, 2), T, "cloth", 0.95, tile=0.09)
    look([ring(0.041, 0.0042, [0, 0.253, 0], sides=18, around=5), ring(0.041, 0.0042, [0, 0.2605, 0], [2, 0, 3], 18, 5)], "#5a4a30", "rope", 0.9, tile=0.02)
    for side in (-1, 1):
        look(tube([(side * 0.004, 0.256, 0.044), (side * 0.03, 0.245, 0.066), (side * 0.04, 0.2, 0.108), (side * 0.034, 0.165, 0.14)], 0.0033, 5, steps=3), "#5a4a30", "rope", 0.9, tile=0.02)
    seal = place(cylinder(0.02, 0.006, sides=14), [0.034, 0.158, 0.146], [66, 0, 0])
    look(seal, "#8a2c1e", rough=0.4)


@thing("Bedding for a bunk: mattress, blanket and pillow", olive="#565b41", gray="#5e6263", rust="#7a4030")
def bedding(): # 1.92 long along x, 0.78 deep, its pillow at -x. Stands on the frame.
    ticking = box([1.9, 0.115, 0.76], [0, 0, 0], 0.035, 3)
    look(rough_up(finer(ticking, 1), 0.006, 0.2, 1), "#b9b094", "paper_stripe", 0.95, tile=0.3)
    for y in (0.018, 0.098):
        look(tube([(x, y, z) for x, z in [(-0.945, -0.36), (-0.93, -0.378), (0.93, -0.378), (0.945, -0.36), (0.945, 0.36), (0.93, 0.378), (-0.93, 0.378), (-0.945, 0.36)]], 0.0055, 5, True, 1), "#8f8a70", "cloth", 0.95)
    dice = random.Random(9)
    cells_x, cells_z = 26, 22
    points, faces = [], []
    waves = [(dice.uniform(3, 11), dice.uniform(-9, 9), dice.uniform(0, 6), dice.uniform(0.002, 0.0055)) for _i in range(9)]
    for i in range(cells_x + 1):
        x = -0.42 + 1.375 * i / cells_x
        for j in range(cells_z + 1):
            v = (j / cells_z - 0.5) * 1.06
            z = max(-0.4, min(0.4, v))
            drop = max(0, abs(v) - 0.4)
            y = 0.123 - drop + sum(h * math.sin(x * a + z * b + c) for a, b, c, h in waves) * (1 if drop == 0 else 0.4)
            points.append((x, y + 0.004, z + math.copysign(0.004 + 0.006 * math.sin(x * 14), v) * (drop > 0)))
    n = cells_z + 1
    for i in range(cells_x):
        for j in range(cells_z):
            faces.append((i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j))
    cover = kit.mesh(points, faces, smooth=80)
    kit.apply(_thick(cover, 0.009))
    look(cover, T, "wool", 0.97, tile=0.16)
    fold = kit.mesh([(-0.42 + 0.17 * i, p[1] + 0.012 + 0.004 * math.sin(k * 1.3), p[2] * 1.004) for i in range(2) for k, p in enumerate(points[:n])], [(j, j + 1, n + j + 1, n + j) for j in range(n - 1)], smooth=80)
    kit.apply(_thick(fold, 0.007))
    look(fold, "#cfc8b2", "cloth", 0.95, tile=0.12)
    for x in (0.55, 0.62):
        band = kit.mesh([(x + 0.03 * i, p[1] + 0.0115, p[2] * 1.012) for i in range(2) for p in points[n * 18:n * 19]], [(j, j + 1, n + j + 1, n + j) for j in range(n - 1)], smooth=80)
        look(band, "#c3b995", "wool", 0.97, tile=0.16)
    pillow = cushion([0.36, 0.13, 0.58], [-0.74, 0.108, 0], 0.62, [0, 2, -4], 6)
    look(rough_up(pillow, 0.009, 0.09, 5), "#d6cfba", "cloth", 0.95, tile=0.12)


def _thick(sheet, thick: float):
    solid = sheet.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = thick
    solid.offset = 0
    return sheet


@thing("Folded blanket", gray="#5a666c", rust="#6b4a3a", olive="#566048")
def blanket(): # 0.88 by 0.1 by 0.58.
    wool = dict(cloth="wool", rough=0.97, tile=0.16)
    for i in range(4):
        y = 0.012 + i * 0.0245
        fold = [(0.285, y - 0.002), (0.2, y), (0.0, y + 0.002), (-0.2, y), (-0.28, y + 0.002)]
        if i % 2 == 0: # Joined to the next layer at the front, and that one to the next at the back.
            fold = [(-0.28, y), (0.0, y + 0.001), (0.26, y), (0.283, y + 0.006), (0.288, y + 0.0125), (0.283, y + 0.019), (0.26, y + 0.0245)]
        sheet = finer(ribbon(fold, 0.86 - 0.012 * (i % 3), 0.021), 1)
        look(rough_up(sheet, 0.005, 0.1, i * 3), T, **wool)
    for x in (-0.33, -0.29, 0.31):
        band = ribbon([(-0.27, 0.1), (0.0, 0.102), (0.262, 0.0985), (0.288, 0.092), (0.2935, 0.086)], 0.02, 0.004)
        look(place(band, [x, 0, 0]), "#c3b995", **wool)


@thing("Bale of straw")
def straw_bale(): # 0.9 by 0.42 by 0.46.
    bale = finer(box([0.88, 0.41, 0.45], [0, 0, 0], 0.03, 2), 2)
    look(rough_up(rough_up(bale, 0.022, 0.05, 1), 0.02, 0.17, 4), "#b3924a", "hair", 1.0, tile=0.16)
    dice = random.Random(3)
    straws = []
    for i in range(110):
        side = dice.randrange(5)
        a, b = dice.uniform(-0.5, 0.5), dice.uniform(-0.5, 0.5)
        at = {0: (a * 0.88, 0.41, b * 0.45), 1: (a * 0.88, 0.2 + b * 0.38, 0.225), 2: (a * 0.88, 0.2 + b * 0.38, -0.225), 3: (0.44, 0.2 + a * 0.38, b * 0.44), 4: (-0.44, 0.2 + a * 0.38, b * 0.44)}[side]
        far = dice.uniform(0.05, 0.12)
        straws.append(place(box([0.0035, far, 0.0025], [0, -far / 2, 0], 0), at, [dice.uniform(0, 360), dice.uniform(0, 360), dice.uniform(0, 360)]))
    look(straws, "#cdb064", rough=1.0)
    for x in (-0.24, 0.24):
        look(tube([(x, 0.0, -0.228), (x, 0.0, 0.228), (x + 0.004, 0.2, 0.236), (x, 0.418, 0.222), (x, 0.42, -0.222), (x - 0.004, 0.2, -0.236)], 0.0045, 5, True, 2), "#8a6a3a", "rope", 0.95, tile=0.02)


# Play.

@thing("Toys from the shelter: blocks, a ball and a truck")
def toys():
    dice = random.Random(2)
    for (x, y, z, turn), color in zip([(0, 0, 0, 10), (0.09, 0, 0.02, 30), (0.04, 0.0705, 0.01, 50), (-0.12, 0, 0.08, 0)], ["#a63a2c", "#c39a3a", "#3f5d85", "#4d7a46"]):
        group = [wood(box([0.066, 0.066, 0.066], [0, 0, 0], 0.005, 2), "#c4a470", 0.6)]
        for face in ([0, 0, 0], [0, 90, 0], [0, 180, 0], [0, 270, 0], [-90, 0, 0]):
            frame = [(-0.024, -0.024), (0.024, -0.024), (0.024, 0.024), (-0.024, 0.024)]
            edge = tube([(p, q, 0.0335) for p, q in frame], 0.0022, 4, True, 1)
            mark = [slab(curve([(-0.011, -0.012), (0.011, -0.012), (0.0, 0.015)], 1), 0.002, [0, 0, 0.0335], 0.0), place(cylinder(0.0125, 0.002, sides=12, round=0), [0, 0, 0.0327], [90, 0, 0]), slab([(-0.012, -0.004), (0.012, -0.004), (0.012, 0.004), (-0.012, 0.004)], 0.002, [0, 0, 0.0335], 0.0, [0, 0, 45])]
            chosen = dice.randrange(3)
            for i, m in enumerate(mark):
                if i != chosen:
                    bpy.data.objects.remove(m)
            for part in (edge, mark[chosen]):
                look(place(place(part, [0, 0.0, 0]), [0, 0, 0], face), color, "paint", 0.55)
                place(part, [0, 0.033, 0])
                group.append(part)
        for part in group:
            place(part, [x, y, z], [0, turn, 0])
    # The ball has six painted segments.
    for i in range(6):
        rows = 10
        points = [(0.08 * math.sin(math.pi * r / rows) * math.cos(math.tau * (i + s / 4) / 6), 0.08 - 0.08 * math.cos(math.pi * r / rows), 0.08 * math.sin(math.pi * r / rows) * math.sin(math.tau * (i + s / 4) / 6)) for r in range(rows + 1) for s in range(5)]
        piece = kit.mesh(points, [(r * 5 + s, (r + 1) * 5 + s, (r + 1) * 5 + s + 1, r * 5 + s + 1) for r in range(rows) for s in range(4)], smooth=80)
        kit._outward(piece)
        bend(piece, lambda x, y, z: [x, y, z])
        look(place(place(piece, [0, -0.08, 0]), [0.35, 0.08, 0.1], [24, 0, 18]), ["#a03028", "#d8d0bc"][i % 2], "paint", 0.4)
    # A tin truck with a wooden bed.
    parts = [look(box([0.055, 0.062, 0.07], [0.055, 0.026, 0], 0.008, 2), "#3f5d85", "paint", 0.35, 0.2), look(box([0.045, 0.03, 0.064], [0.1, 0.026, 0], 0.007, 2), "#3f5d85", "paint", 0.35, 0.2),
             look(box([0.2, 0.01, 0.05], [0.015, 0.018, 0], 0.002, 1), "#24262a", rough=0.5), look(box([0.036, 0.022, 0.0715], [0.057, 0.058, 0], 0.003, 1), "#1b2024", rough=0.15),
             look(box([0.003, 0.02, 0.05], [0.0835, 0.06, 0], 0.001, 1), "#1b2024", rough=0.15), wood(box([0.115, 0.006, 0.076], [-0.034, 0.03, 0], 0.002, 1), "#b08a52", 0.6)]
    for z in (-0.036, 0.036):
        parts.append(wood(box([0.115, 0.03, 0.005], [-0.034, 0.034, z], 0.0015, 1), "#a63a2c", 0.5))
        for x in (-0.055, 0.088):
            parts.append(look(place(lathe([[0, 0], [0.011, 0], [0.013, 0.002], [0.0215, 0.002], [0.0235, 0.005], [0.0235, 0.013], [0.0215, 0.016], [0, 0.016]], sides=18), [x, 0.0235, z * 1.02 - (0.0 if z > 0 else 0.0)], [90 if z > 0 else -90, 0, 0]), "#1c1b1a", rough=0.7))
            parts.append(brass(place(ball([0.006, 0.006, 0.003], sides=8), [x, 0.0235, z * 1.02 + math.copysign(0.0165, z)]), STEEL))
    for x in (-0.09, 0.022):
        parts.append(wood(box([0.005, 0.03, 0.072], [x, 0.034, 0], 0.0015, 1), "#a63a2c", 0.5))
    for z in (-0.02, 0.02):
        parts.append(brass(place(ball([0.003, 0.006, 0.006], sides=8), [0.123, 0.042, z]), "#d8d0bc"))
    for part in parts:
        place(part, [-0.4, 0, 0.0], [0, 18, 0])


@thing("Washing on a line")
def washing(): # Hangs from the shelter's line, 4.4 m long, which sags 0.08 m in the middle. The origin is the line's lowest point.
    sag = lambda x: 0.08 * abs(x) / 2.2
    _shirt("#b9b3a0", [-1.6, sag(1.6), 0], 0.21, 0.68, 0.1, 1)
    _shirt("#8a5a4c", [1.0, sag(1.0), 0], 0.18, 0.54, 0.08, 4)
    for x, w, h, color, cloth_of, seed in ((-0.9, 0.36, 0.5, "#76869a", "plush", 2), (-0.35, 0.2, 0.3, "#b5a27a", "plush", 5), (0.3, 0.6, 0.8, "#b9b3a0", "cloth", 7)):
        cells = 14
        points = [(x + (i / cells - 0.5) * w, sag(x + (i / cells - 0.5) * w) - h * j / cells, 0.022 * math.sin(i * 1.1 + seed) * (0.15 + 0.85 * j / cells)) for j in range(cells + 1) for i in range(cells + 1)]
        towel = kit.mesh(points, [(j * 15 + i, j * 15 + i + 1, j * 15 + i + 16, j * 15 + i + 15) for j in range(cells) for i in range(cells)], smooth=80)
        kit.apply(_thick(towel, 0.007))
        look(towel, color, cloth_of, 0.97, tile=0.09)
    for x in (1.55, 1.7):
        y = sag(x)
        sock = tube([(x, y, 0), (x + 0.004, y - 0.12, 0.004), (x + 0.002, y - 0.2, 0.006), (x + 0.012, y - 0.245, 0.03), (x + 0.016, y - 0.255, 0.085)], [0.034, 0.033, 0.034, 0.036, 0.026], 10, steps=3)
        look(sock, "#5a6068", "knit", 0.95, tile=0.07)
        look(tube([(x, y + 0.002, 0), (x + 0.001, y - 0.03, 0.001)], [0.0365, 0.036], 10, steps=1), "#8a3a2c", "knit", 0.95, tile=0.07)
    for x in (-1.78, -1.42, -1.05, -0.75, -0.43, -0.27, 0.04, 0.3, 0.56, 0.86, 1.14, 1.55, 1.7):
        _peg(x, sag(x) + 0.03)


@thing("Evergreen with glass balls, in a stand")
def tree(): # 1.9 m high.
    dice = random.Random(12)
    wood(tube([(0, 0.0, 0), (0.004, 0.9, 0), (0, 1.8, 0)], [0.035, 0.024, 0.006], 8, steps=1), "#4a3524", 0.95)
    look(box([0.42, 0.035, 0.05], [0, 0, 0], 0.004, 1), "#5a4430", "wood", 0.8)
    look(box([0.05, 0.035, 0.42], [0, 0.0352, 0], 0.004, 1), "#5a4430", "wood", 0.8)
    points, faces, dark = [], [], []

    def twig(base, tip, wide):
        """A flat spray of needles, notched along both sides."""
        base, tip = kit.Vector(base), kit.Vector(tip)
        ahead = tip - base
        side = ahead.cross(kit.Vector((0, 1, 0))).normalized() * wide
        start_at = len(points)
        steps = 5
        for i in range(steps):
            t, u = i / steps, (i + 0.75) / steps
            shrink = 1 - 0.75 * t
            a = base + ahead * t
            points.extend([a, a + ahead * 0.16 + side * shrink, a + ahead * 0.2, a + ahead * 0.16 - side * shrink])
            points[-3] = points[-3] - kit.Vector((0, wide * 0.35, 0))
            points[-1] = points[-1] - kit.Vector((0, wide * 0.35, 0))
            k = start_at + i * 4
            faces.extend([(k, k + 1, k + 2), (k, k + 2, k + 3)])
        k = len(points)
        points.extend([base + ahead * 0.85 + side * 0.18, tip, base + ahead * 0.85 - side * 0.18])
        faces.append((k, k + 1, k + 2))
    for level in range(15):
        y = 0.3 + 1.52 * (level / 14) ** 0.92
        far = 0.62 * (1 - (y - 0.25) / 1.72) + 0.05
        count = 12 - level // 2
        for i in range(count):
            a = math.tau * (i + 0.5 * (level % 2)) / count + dice.uniform(-0.15, 0.15)
            r = far * dice.uniform(0.86, 1.08)
            out = kit.Vector((math.cos(a), 0, math.sin(a)))
            root, end = kit.Vector((0, y, 0)) + out * 0.02, kit.Vector((0, y - r * 0.32 + 0.03, 0)) + out * r
            twig(root, end, 0.075 + 0.1 * far)
            for part, turn in ((0.35, 0.75), (0.35, -0.75), (0.62, 0.65), (0.62, -0.65)):
                at = root.lerp(end, part)
                way = kit.Vector((math.cos(a + turn), -0.28, math.sin(a + turn)))
                twig(at, at + way * r * 0.42 * (1.15 - part * 0.6), 0.045 + 0.05 * far)
    look(kit.mesh(points, faces, smooth=80), "#2f4a30", "hair", 0.95, tile=0.09)
    for i in range(26):
        t = (i + 0.5) / 26
        y = 0.36 + 1.35 * t
        r = (0.62 * (1 - (y - 0.25) / 1.72) + 0.03) * 0.93
        a = i * 2.39996
        at = [r * math.cos(a), y - r * 0.3 - 0.02, r * math.sin(a)]
        color = ["#a63a2c", "#c39a3a", "#36506a", "#a9abad"][i % 4]
        look(ball(0.03, at, sides=12), color, rough=0.16, metal=0.55)
        brass(lathe([[0.006, 0], [0.006, 0.008], [0, 0.009]], [at[0], at[1] + 0.029, at[2]], 8))
    star = [(math.sin(math.pi * k / 5) * (0.08 if k % 2 == 0 else 0.034), math.cos(math.pi * k / 5) * (0.08 if k % 2 == 0 else 0.034)) for k in range(10)][::-1]
    brass(slab(star, 0.012, [0, 1.86, 0], 0.003, steps=1), "#c39a3a", 0.25)


# Telephones.

@thing("Mannequin for a shop window")
def mannequin(): # 1.81 m without a hat.
    linen = dict(cloth="cloth", rough=0.9, tile=0.08)
    look(lathe([[0, 0.012], [0.14, 0.012], [0.17, 0.004], [0.172, 0.0], [0.176, 0.004], [0.17, 0.016], [0.05, 0.03], [0.022, 0.045], [0.018, 0.06], [0, 0.06]], sides=28), "#3c4239", "worn", 0.45, 0.5)
    look(cylinder(0.012, 0.84, [0, 0.05, 0], sides=12), "#8a8d8f", "worn", 0.35, 0.85)
    brass(lathe([[0.012, 0], [0.019, 0.003], [0.019, 0.03], [0.012, 0.034]], [0, 0.66, 0], 14))
    rows = [oval(w, d, y, 28, 1.0, (0, z)) for y, w, d, z in [(0.86, 0.118, 0.085, 0.0), (0.872, 0.15, 0.105, 0), (0.94, 0.172, 0.118, -0.006), (1.01, 0.17, 0.116, -0.006), (1.09, 0.142, 0.098, 0), (1.16, 0.122, 0.088, 0.002), (1.23, 0.132, 0.094, 0.004), (1.31, 0.152, 0.114, 0.012), (1.37, 0.16, 0.12, 0.014), (1.44, 0.168, 0.1, 0.002), (1.5, 0.165, 0.076, -0.008), (1.535, 0.125, 0.06, -0.012), (1.555, 0.075, 0.052, -0.012), (1.575, 0.053, 0.048, -0.008), (1.62, 0.048, 0.046, 0.0)]]
    look(loft(rows, smooth=80), "#bda983", **linen)
    for x in (-1, 1):
        look(tube([(x * 0.062, 0.875, 0.095), (x * 0.075, 1.02, 0.102), (x * 0.052, 1.16, 0.082), (x * 0.076, 1.33, 0.12), (x * 0.09, 1.45, 0.082), (x * 0.075, 1.53, 0.03)], 0.0016, 3, steps=3), "#8a7650", "cloth", 0.9)
        brass(place(lathe([[0, 0], [0.04, 0], [0.042, 0.004], [0.036, 0.01], [0, 0.013]], sides=18), [x * 0.158, 1.462, -0.006], [0, 0, x * -78]))
    look(tube([(0, 0.875, 0.108), (0, 1.02, 0.113), (0, 1.16, 0.091), (0, 1.32, 0.128), (0, 1.44, 0.104), (0, 1.55, 0.042)], 0.0016, 3, steps=3), "#8a7650", "cloth", 0.9)
    head = melt([loft([oval(w, d, y, 24, 1.0, (0, z)) for y, w, d, z in [(1.585, 0.028, 0.03, 0.045), (1.6, 0.047, 0.054, 0.034), (1.64, 0.06, 0.076, 0.022), (1.69, 0.071, 0.09, 0.012), (1.74, 0.075, 0.096, 0.004), (1.785, 0.067, 0.086, -0.002), (1.81, 0.046, 0.06, -0.006), (1.82, 0.016, 0.02, -0.006)]]),
                 tube([(0, 1.56, -0.004), (0, 1.62, 0.002), (0, 1.66, 0.0)], [0.047, 0.045, 0.045], 14), tube([(0, 1.712, 0.097), (0, 1.682, 0.113), (0, 1.672, 0.104)], [0.007, 0.012, 0.008], 8), ball([0.021, 0.007, 0.01], [0, 1.644, 0.092]), ball([0.017, 0.012, 0.012], [0, 1.608, 0.078])], 0.0065, 900, 4)
    bend(head, lambda x, y, z: [x, y, z - 0.011 * math.exp(-((abs(x) - 0.031) / 0.017) ** 2 - ((y - 1.706) / 0.014) ** 2) * (z > 0.05)])
    look(head, "#cdbb98", "plaster", 0.62, tile=0.4)


# From the lost and found.

def _find(kind: str):
    return finds.kinds[kind]


for _name, _kind, _about, _tint in [("table_radio", "radio", "Table radio", "#1c1512"), ("telephone", "telephone", "Desk telephone", "#1a1919"), ("fedora_gray", "fedora", "Fedora", "#4a4e50"),
                                    ("flat_cap_brown", "cap", "Flat cap", "#5a4636"), ("umbrella_black", "umbrella", "Rolled umbrella", "#2b2a2a"), ("umbrella_red", "umbrella", "Rolled umbrella", "#6b2f2a"),
                                    ("umbrella_green", "umbrella", "Rolled umbrella", "#46543c"), ("cello_case", "cello_case", "Cello case", "#2a2320"), ("cello_case_brown", "cello_case", "Cello case", "#5b3420"), ("thermos_red", "thermos", "Vacuum flask", "#a63a2c"), ("trunk_brown", "trunk", "Trunk", "#5b3420"), ("trunk_green", "trunk", "Trunk", "#33463a"), ("suitcase_tan", "suitcase", "Suitcase", "#7a5230"), ("suitcase_blue", "suitcase", "Suitcase", "#2f3a44")]:
    things[_name] = (_find(_kind), _about, _tint)


# Seen close up on floors and shelves, so they keep far more of the scan than the lost and found's.
def _pair():
    finds._shoe(1100, [-0.055, 0, 0])
    finds._shoe(1100, [0.055, 0, 0.004], True)


for _color, _tint in (("black", "#2a2320"), ("brown", "#6b4226")):
    things["shoes_" + _color] = (_pair, "Pair of shoes", _tint)


# Saving.

def _save(name: str, about: str, tint: str) -> None:
    for old in [o for o in bpy.context.scene.objects if not o.get("open")]:
        bpy.data.objects.remove(old)
    shapes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for shape in shapes:
        data = shape.data
        data.transform(TO_BLENDER)
        data.shade_smooth()
        data.set_sharp_from_angle(angle=math.radians(shape.get("smooth", 40)))
        flat = shape.modifiers.new("flat", "WEIGHTED_NORMAL")
        flat.keep_sharp = True
        kit.apply(shape)
        while len(data.uv_layers) > 1:
            data.uv_layers.remove(data.uv_layers[1])
        if data.uv_layers:
            data.uv_layers[0].name = "UVMap"
    kit._shade(shapes, 0.7)
    for shape in shapes:
        cloth, color, metal, rough = shape.data.materials[0].name.split("|")
        by = float(color[1:] or 1) if color[0] == "t" else 1.0
        paint = [kit._linear(int((tint if color[0] == "t" else color)[i:i + 2], 16) / 255) * by for i in (1, 3, 5)]
        paint = [min(1.0, p * finds.gain(cloth)) for p in paint]
        shade = shape.data.color_attributes["Color"]
        values = numpy.zeros(len(shade.data) * 4, "float32")
        shade.data.foreach_get("color", values)
        values = values.reshape(-1, 4) * [*paint, 1]
        shade.data.foreach_set("color", values.ravel())
        # Few surfaces: near enough shines are one.
        near = f"{cloth}|{round(float(metal) * 2) / 2}|{max(0.1, round(float(rough) * 5) / 5)}"
        surface = bpy.data.materials.get(near)
        if surface is None:
            surface = bpy.data.materials.new(near)
            surface.use_nodes = True
            shader = surface.node_tree.nodes["Principled BSDF"]
            shader.inputs["Base Color"].default_value = (1, 1, 1, 1)
            shader.inputs["Metallic"].default_value = float(near.split("|")[1])
            shader.inputs["Roughness"].default_value = float(near.split("|")[2])
        shape.data.materials.clear()
        shape.data.materials.append(surface)
    with bpy.context.temp_override(active_object=shapes[0], object=shapes[0], selected_editable_objects=shapes, selected_objects=shapes):
        if len(shapes) > 1:
            bpy.ops.object.join()
    whole = shapes[0]
    kit.thin(whole, FACES.get(name) or FACES.get(name.split("_")[0]) or FACES.get(name.rpartition("_")[0], 1000))
    whole.name = whole.data.name = "basement_" + name
    whole.location = (0, 0, 0)
    folder = ROOT / "art/models" / ("basement_" + name)
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"basement_{name}.gltf"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLTF_SEPARATE", export_animations=False, export_extras=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    model = json.loads(path.read_text())
    images = []
    for surface in model["materials"]:
        cloth = surface["name"].split("|")[0]
        surface["name"] = surface["name"].replace("|", "_")
        if cloth in ("print", "paper", "leather", "wood", "worn", "plush"): # Seen from one side, or with its own back.
            surface.pop("doubleSided", None)
        if cloth == "plain":
            continue
        picture = ROOT / SHARED / f"{cloth}.webp"
        picture.parent.mkdir(parents=True, exist_ok=True)
        if not picture.exists():
            finds.cloths[cloth].save(picture, quality=88, method=6)
        uri = f"../../textures/basement_things/{cloth}.webp"
        if uri not in images:
            images.append(uri)
        surface["pbrMetallicRoughness"]["baseColorTexture"] = {"index": images.index(uri)}
    if images:
        model["images"] = [{"uri": uri, "mimeType": "image/webp"} for uri in images]
        model["textures"] = [{"source": i, "sampler": 0} for i in range(len(images))]
        model["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    surfaces = len(model["meshes"][0]["primitives"])
    kit._use_colors(model)
    path.write_text(json.dumps(model, separators=(",", ":")))
    whole.data.calc_loop_triangles()
    span = [max(v.co[i] for v in whole.data.vertices) - min(v.co[i] for v in whole.data.vertices) for i in (0, 2, 1)]
    size = sum(p.stat().st_size for p in folder.iterdir() if p.suffix != ".import") // 1024
    print(f"basement_{name}: {len(whole.data.loop_triangles)} triangles, {surfaces} surfaces, {size} KB, {span[0]:.2f} x {span[1]:.2f} x {span[2]:.2f}", flush=True)
    own = ["Made for Skyrise", "Skyrise", "Own work"]
    path = f"art/models/basement_{name}/"
    finds.record(path, [[path, *finds.credit("shoe")]] if name.startswith("shoes_") else [[path, f"{about}, made by tools/assets/basement_things.py", *own]])
    finds.record(SHARED + "/", [[SHARED + "/", "Gray cloth, leather, wood and metal, made by tools/assets/freight_finds.py", *own]])


def main() -> None:
    chosen = [n for n in things if not sys.argv[1:] or any(n == a or n.startswith(a + "_") for a in sys.argv[1:])]
    link = kit.mesh

    def opened(*args, **more):
        made = link(*args, **more)
        made["open"] = 1
        return made
    old_bring = finds.bring

    def opened_bring(*args, **more):
        made = old_bring(*args, **more)
        made["open"] = 1
        return made
    finds.bring = opened_bring
    bad = []
    for name in chosen:
        kit.mesh = link
        kit.start()
        kit.mesh = opened
        if len(finds.cloths) < 5:
            finds._draw_cloths()
        make, about, tint = things[name]
        try:
            make()
            _save(name, about, tint)
        except Exception:
            import traceback
            traceback.print_exc()
            bad.append(name)
    if bad:
        sys.exit("Failed: " + " ".join(bad))


if __name__ == "__main__":
    main()
