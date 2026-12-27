#!/usr/bin/env python3
"""Sculpts the abandoned subway's models: wheels, the barber's things, river columns, larkspur and the company's model.

  ~/.cache/skyrise-tools/blender/bin/python tools/subway/models.py [NAME...] [--look FOLDER]

See "Sculpted models" in CLAUDE.md. Each function gives the nodes of art/models/subway_NAME/NAME.glb.
"""
import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "floors"))
import kit
from kit import box, cut_out, lathe, tube

WORN, RUST, SOOT = "#a9a59c r0.3 m0.7", "#5a3a2a r0.8 m0.2", "#2c2522 r0.8 m0.2"
BRASS, NICKEL, PORCELAIN = "#b08a45 r0.3 m0.9", "#b9b4a8 r0.2 m0.9", "#efe9dc r0.2"
OAK, OAK_DARK, OXBLOOD = "#6b4226 r0.4", "#4a2c19 r0.4", "#571b17 r0.4"


def streaked(thing, to, seed=0, by=0.55, size=0.12):
    """Rust or wear in patches, in the points' colors."""
    other = kit.Vector(kit._linear(to))
    away = kit.Vector((seed * 3.7, seed * 1.9, seed * 5.3))
    def how(at, color):
        n = kit.noise.noise((at + away) / size) * 0.5 + 0.5
        return color.lerp(other, max(0.0, min(1.0, (n - 0.35) * 2.2)) * by)
    return kit.tint(thing, how)


class Blocks_:
    """Many small boxes and roofs as one mesh, which is far quicker than a thing for each."""

    def __init__(self):
        self.dots, self.faces, self.colors = [], [], []

    def _put(self, dots, faces, color):
        at = len(self.dots)
        self.dots += [tuple(kit.game(*d)) for d in dots]
        self.faces += [[at + i for i in f] for f in faces]
        self.colors += [kit._linear(color.split()[0])] * len(faces)

    def box(self, size, at, color):
        w, h, d = size[0] / 2, size[1], size[2] / 2
        x, y, z = at
        dots = [(x + a * w, y + c * h, z + e * d) for c in (0, 1) for a, e in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self._put(dots, [(7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)

    def roof(self, wide, high, deep, at, color):
        x, y, z = at
        w, d = wide / 2, deep / 2
        dots = [(x - w, y, z - d), (x + w, y, z - d), (x + w, y, z + d), (x - w, y, z + d), (x, y + high, z - d), (x, y + high, z + d)]
        self._put(dots, [(3, 5, 4, 0), (1, 4, 5, 2), (0, 4, 1), (2, 5, 3)], color)

    def flower(self, middle, ring, color, thick):
        """Petals round a pale eye, seen from both sides."""
        n = len(ring)
        for way in (1, -1):
            dots = [middle + thick * way, *[p + thick * way for p in ring]]
            faces = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
            self._put(dots, faces if way > 0 else [f[::-1] for f in faces], color)
        eye = [middle + thick * 2.5 + (p - middle) * 0.24 for p in ring[::4]]
        self._put(eye, [tuple(range(5))], "#e9e4d2")

    def made(self, rough=0.85):
        mesh = kit.bpy.data.meshes.new("blocks")
        mesh.from_pydata(self.dots, [], self.faces)
        thing = kit._add("blocks", mesh, "#ffffff r%s" % rough, smooth=False)
        layer = mesh.color_attributes["Color"]
        for face, color in zip(mesh.polygons, self.colors):
            for loop in face.loop_indices:
                layer.data[loop].color = (*color, 1)
        return thing


def wheelset():
    """Two spoked iron wheels on an axle along Z, with the motor's gear beside one. The origin is the middle of the axle."""
    parts = []
    lying = (90, 0, 0)
    parts.append(streaked(lathe([(0, -0.9), (0.035, -0.9), (0.042, -0.893), (0.042, -0.88), (0.05, -0.875), (0.05, -0.8), (0.062, -0.79), (0.07, -0.62), (0.058, -0.45), (0.055, 0), (0.058, 0.45), (0.07, 0.62), (0.062, 0.79), (0.05, 0.8), (0.05, 0.875), (0.042, 0.88), (0.042, 0.893), (0.035, 0.9), (0, 0.9)], "#6f675e r0.45 m0.5", turn=lying, sides=20), "#4a3024", 1))
    for way in (-1, 1): # The outer face looks along `way`.
        turn = (90 * way, 0, 0)
        at = (0, 0, 0.72 * way)
        # Outline from the inner face over the flange, along the tread to the outer face.
        parts.append(lathe([(0.352, -0.062), (0.43, -0.062), (0.439, -0.057), (0.442, -0.048), (0.437, -0.037), (0.418, -0.028), (0.41, -0.018), (0.406, 0.05), (0.4, 0.058), (0.392, 0.06)], WORN, at, turn, 48, 50))
        parts.append(streaked(lathe([(0.392, 0.06), (0.36, 0.06), (0.352, 0.05), (0.34, 0.012), (0.336, 0), (0.34, -0.012), (0.352, -0.05), (0.352, -0.062)], RUST, at, turn, 48, 50), "#2c2522", 2))
        parts.append(streaked(lathe([(0.05, -0.085), (0.115, -0.085), (0.125, -0.075), (0.13, -0.03), (0.13, 0.03), (0.12, 0.075), (0.108, 0.09), (0.078, 0.092), (0.074, 0.1), (0.05, 0.1)], RUST, at, turn, 28), "#2c2522", 3))
        for i in range(8): # Spokes that widen where they meet hub and rim, dished toward the outside.
            a = math.tau * i / 8
            outline = [(0.112, -0.05), (0.15, -0.032), (0.24, -0.026), (0.31, -0.034), (0.348, -0.062), (0.348, 0.062), (0.31, 0.034), (0.24, 0.026), (0.15, 0.032), (0.112, 0.05)]
            spoke = cut_out([(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in outline], 0.052, RUST, (0, 0, 0.72 * way + 0.004 * way), r=0.012)
            parts.append(streaked(spoke, "#2c2522", 4 + i))
        for i in range(8): # Balance holes' plugs and bolts on the hub.
            a = math.tau * (i + 0.5) / 8
            parts.append(lathe([(0, 0), (0.011, 0), (0.011, 0.007), (0.006, 0.01), (0, 0.01)], SOOT, (0.095 * math.cos(a), 0.095 * math.sin(a), 0.808 * way), turn, 8))
    teeth, n = [], 44
    for i in range(n):
        for k, r in ((-0.3, 0.226), (-0.16, 0.248), (0.16, 0.248), (0.3, 0.226)):
            a = math.tau * (i + k) / n
            teeth.append((r * math.cos(a), r * math.sin(a)))
    parts.append(streaked(cut_out(teeth, 0.09, "#4a433c r0.4 m0.6", (0, 0, -0.47), holes=[kit.circle(0.06, 0.13 * math.cos(math.tau * i / 5), 0.13 * math.sin(math.tau * i / 5), 14) for i in range(5)]), "#1c1815", 7))
    parts.append(lathe([(0.05, -0.07), (0.085, -0.07), (0.09, -0.06), (0.09, 0.06), (0.085, 0.07), (0.05, 0.07)], SOOT, (0, 0, -0.47), lying, 20))
    kit.shade(parts, .1, .6)
    return {"Wheelset": parts}


def river_column():
    """A riveted iron column on a granite footing, for the river crossing: 9.05 m from its foot to the girder it holds."""
    paint, stone = "#4d5a50 r0.6 m0.15", "#70685a r0.9"
    iron, rock = [], []
    # The footing: courses of stone that step in, the top one with a sloping edge.
    y = 0.0
    for wide, high in ((1.5, 0.62), (1.42, 0.52), (1.42, 0.52), (1.3, 0.48)):
        n = 2
        for a in range(n):
            for c in range(n):
                w = wide / n
                rock.append(box((w - 0.012, high - 0.012, w - 0.012), ((a - 0.5) * w, y, (c - 0.5) * w), stone, r=0.03))
        y += high
    rock.append(box((1.16, 0.22, 1.16), (0, y, 0), "#a39b8c r0.8", r=0.06, steps=3))
    rock.append(box((1.24, y, 1.24), (0, 0, 0), "#4a443a r0.95", r=0, steps=1)) # The mortar behind the joints.
    for i, one in enumerate(rock):
        kit.rumple(one, .008, .15, i)
        kit.tint(one, lambda at, color: color * (0.32 + 0.68 * min(1.0, max(0.0, (at.y - 1.05) / 0.5)))) # Wet and weedy below.
    y += 0.22
    top = 9.05
    # The base plate with its bolts and gussets.
    iron.append(box((0.92, 0.05, 0.92), (0, y, 0), paint, r=0.008))
    for a in (-0.38, 0.38):
        for c in (-0.38, 0.38):
            iron.append(lathe([(0, 0), (0.038, 0), (0.038, 0.03), (0.02, 0.034), (0.02, 0.07), (0, 0.074)], SOOT, (a, y + 0.05, c), sides=6))
    foot = y + 0.05
    for quarter in range(4):
        iron.append(cut_out([(0.2, 0), (0.42, 0), (0.42, 0.05), (0.26, 0.42), (0.2, 0.42)], 0.03, paint, (0, foot, 0), (0, 90 * quarter + 45, 0), r=0.004))
    # The shaft is four rolled segments joined along flanges, as Phoenix columns are.
    high = top - foot - 0.62
    segment = []
    for q in range(4):
        for k in range(7):
            a = math.pi / 2 * (q + (k + 0.55) / 7.1)
            segment.append((0.2 * math.cos(a), 0.2 * math.sin(a)))
    iron.append(cut_out(segment, high, paint, (0, foot + high / 2, 0), (90, 0, 0)))
    for q in range(4):
        a = 90 * q
        c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
        iron.append(box((0.14, high, 0.034), (0.25 * c, foot, 0.25 * d), paint, r=0.004, turn=(0, -a, 0), steps=1))
        n = 26
        for i in range(n): # Rivets on both faces of each flange.
            for side in (-1, 1):
                at = (0.275 * c - side * 0.017 * d, foot + 0.12 + (high - 0.24) * i / (n - 1), 0.275 * d + side * 0.017 * c)
                iron.append(lathe([(0.019, 0), (0.016, 0.009), (0.008, 0.014), (0, 0.015)], paint, at, (90 if side > 0 else -90, -a, 0) if q % 2 == 0 else (90 if side > 0 else -90, -a, 0), 7))
    # Collars and a flared head with brackets toward the girders.
    for at in (foot + 0.5, foot + high - 0.12):
        iron.append(lathe([(0.2, 0), (0.24, 0), (0.262, 0.03), (0.24, 0.06), (0.2, 0.06)], paint, (0, at, 0), sides=28))
    head = foot + high
    iron.append(lathe([(0.2, 0), (0.235, 0.02), (0.22, 0.07), (0.24, 0.2), (0.3, 0.34), (0.39, 0.44), (0.4, 0.5), (0, 0.5)], paint, (0, head, 0), sides=28))
    iron.append(box((0.9, 0.12, 0.9), (0, head + 0.5, 0), paint, r=0.012))
    for quarter in range(4):
        curve = [(0.2, 0)] + [(1.05 - 0.85 * math.cos(math.pi / 2 * i / 8), 0.72 * math.sin(math.pi / 2 * i / 8) - 0.1) for i in range(9)] + [(1.05, 0.72), (0.2, 0.72)]
        iron.append(cut_out([(0.2, -0.3)] + curve[1:], 0.04, paint, (0, head - 0.12, 0), (0, 90 * quarter, 0), r=0.004))
    for i, one in enumerate(iron):
        streaked(one, "#5a3222", i % 5, 0.8, 0.35)
        kit.tint(one, lambda at, color: color.lerp(kit.Vector(kit._linear("#2a1a12")), 0.75 * max(0.0, 1.0 - (at.y - 2.36) / 0.9)))
    kit.shade(iron + rock, .25, .6, 16)
    return {"Column": iron + rock}


def larkspur():
    """A brass urn of larkspur. The origin is under its foot."""
    dice = random.Random(4)
    green, parts, florets = "#3f6b3a r0.8", [], Blocks_()
    urn = lathe([(0, 0), (0.15, 0), (0.155, 0.02), (0.12, 0.035), (0.06, 0.07), (0.05, 0.11), (0.075, 0.13), (0.16, 0.2), (0.215, 0.3), (0.225, 0.37), (0.2, 0.42), (0.215, 0.445), (0.205, 0.45), (0.185, 0.42), (0.12, 0.38), (0, 0.38)], BRASS, sides=36)
    parts.append(streaked(urn, "#5c5030", 3, 0.6, 0.09))
    for way in (-1, 1):
        parts.append(tube([(0.2 * way, 0.4, 0), (0.29 * way, 0.42, 0), (0.3 * way, 0.33, 0), (0.21 * way, 0.27, 0)], 0.011, BRASS, smooth=4, sides=8))
    colors = ["#4a49a8 r0.8", "#5d57bb r0.8", "#7a62b8 r0.8", "#3c3f93 r0.8", "#c9c3e6 r0.8"]
    for i in range(17):
        a, r = i * 2.4, 0.03 + 0.13 * math.sqrt((i + 0.5) / 17)
        lean = kit.Vector((math.cos(a) * r * 1.6, 0, math.sin(a) * r * 1.6))
        high = dice.uniform(0.62, 0.95) * (1.12 - r * 2)
        foot = kit.Vector((math.cos(a) * r * 0.7, 0.38, math.sin(a) * r * 0.7))
        def on(t, foot=foot, lean=lean, high=high):
            return foot + lean * t * t + kit.Vector((0, high * t, 0))
        parts.append(tube([tuple(on(t / 4)) for t in range(5)], 0.0045, green, sides=4))
        color = colors[dice.choice((0, 0, 1, 1, 2, 3, 4)) if i % 6 else 4]
        n = 17
        for k in range(n): # Florets, from open ones below to buds at the tip.
            t = 0.42 + 0.58 * k / (n - 1)
            size = 0.034 * (1.0 - 0.72 * (k / (n - 1)) ** 1.6)
            b_ = k * 2.4 + i
            out = kit.Vector((math.cos(b_), 0.25, math.sin(b_)))
            at = on(t) + out * (0.012 + size * 0.75)
            if size > 0.014:
                up = out.normalized()
                side = kit.Vector((-math.sin(b_), 0, math.cos(b_)))
                over = side.cross(up)
                spin = dice.uniform(0, 1.2)
                ring = []
                for p in range(5):
                    for d, wide in ((-0.32, 0.8), (0, 1.0), (0.32, 0.8), (0.5, 0.34)):
                        c = math.tau * (p + d) / 5 + spin
                        ring.append(at + (side * math.cos(c) + over * math.sin(c)) * size * wide + up * size * 0.12 * wide)
                florets.flower(at, ring, color, up * 0.0012)
            else:
                parts.append(lathe([(0, -0.009), (0.007, 0), (0.004, 0.012), (0, 0.016)], color if k < n - 2 else green, tuple(at), sides=6))
        for k in range(4): # Feathered leaves low on the stem.
            t = 0.08 + 0.09 * k
            b_ = k * 2.1 + i * 1.3
            at = on(t)
            tip = at + kit.Vector((math.cos(b_) * 0.12, 0.05, math.sin(b_) * 0.12))
            for spread in (-0.5, 0, 0.5):
                end = at + kit.Vector((math.cos(b_ + spread) * 0.13, 0.035 + 0.02 * k, math.sin(b_ + spread) * 0.13))
                parts.append(tube([tuple(at), tuple(at.lerp(end, 0.5) + kit.Vector((0, 0.02, 0))), tuple(end)], 0.0042, green, sides=3))
    parts.append(florets.made(0.8))
    kit.shade(parts, .08, .5, 12)
    return {"Larkspur": parts}


def backbar():
    """The barber's back bar: oak drawers, a marble top with a basin, and a mirror between turned posts. Faces +Z, against the wall at z -0.2."""
    oak, marble = [], []
    wide = 2.0
    oak.append(box((wide - 0.06, 0.08, 0.4), (0, 0, 0.0), OAK_DARK, r=0.006))
    oak.append(box((wide - 0.02, 0.76, 0.42), (0, 0.08, -0.005), OAK, r=0.006))
    for i, x in enumerate((-0.66, 0, 0.66)):
        if i == 1: # A cupboard under the basin.
            for d in (-1, 1):
                oak.append(box((0.28, 0.6, 0.02), (x + d * 0.146, 0.15, 0.208), OAK, r=0.006))
                oak.append(box((0.2, 0.48, 0.02), (x + d * 0.146, 0.21, 0.214), OAK_DARK, r=0.012))
                oak.append(box((0.15, 0.42, 0.02), (x + d * 0.146, 0.24, 0.22), OAK, r=0.009))
                marble.append(lathe([(0, 0), (0.007, 0), (0.006, 0.01), (0.012, 0.018), (0.008, 0.026), (0, 0.027)], BRASS, (x + d * 0.03, 0.46, 0.225), (90, 0, 0), 12))
            continue
        for k in range(3):
            y = 0.15 + 0.205 * k
            oak.append(box((0.58, 0.19, 0.02), (x, y, 0.208), OAK, r=0.007))
            oak.append(box((0.5, 0.12, 0.012), (x, y + 0.035, 0.216), OAK_DARK, r=0.005))
            for d in (-0.15, 0.15):
                marble.append(box((0.05, 0.028, 0.004), (x + d, y + 0.082, 0.223), BRASS, r=0.002, steps=1))
                marble.append(tube([(x + d - 0.02, y + 0.1, 0.225), (x + d - 0.02, y + 0.084, 0.24), (x + d + 0.02, y + 0.084, 0.24), (x + d + 0.02, y + 0.1, 0.225)], 0.003, BRASS, sides=6, smooth=2))
    for x in (-0.97, -0.33, 0.33, 0.97):
        oak.append(box((0.045, 0.74, 0.03), (x, 0.08, 0.21), OAK_DARK, r=0.008))
    top = cut_out(kit.rounded(wide + 0.06, 0.5, 0.02), 0.035, "#d9d3c6 r0.2", (0, 0.875, 0.01), (90, 0, 0), r=0.008, holes=[kit.circle(0.17, 0, 0.02, 28)])
    kit.tint(top, lambda at, color: color * (1.0 - 0.35 * max(0, kit.noise.noise(at * 6 + kit.Vector((at.y, at.z * 3, 0)))) ** 0.5))
    marble.append(top)
    marble.append(lathe([(0.0, -0.05), (0.03, -0.049), (0.1, -0.044), (0.15, -0.026), (0.168, -0.004), (0.176, 0.0)], PORCELAIN, (0, 0.892, -0.01), sides=32))
    marble.append(box((wide + 0.02, 0.12, 0.025), (0, 0.892, -0.2), "#d9d3c6 r0.2", r=0.006))
    for d in (-1, 1): # Taps, each with a cross handle.
        x = d * 0.12
        marble.append(lathe([(0, 0), (0.024, 0), (0.024, 0.008), (0.012, 0.014), (0.012, 0.07), (0.016, 0.075), (0.016, 0.09), (0, 0.092)], NICKEL, (x, 0.892, -0.155), sides=16))
        marble.append(tube([(x, 0.945, -0.155), (x, 0.965, -0.12), (x - d * 0.01, 0.96, -0.075), (x - d * 0.012, 0.935, -0.07)], 0.008, NICKEL, sides=8, smooth=3))
        for a in (0, 90):
            c, s_ = math.cos(math.radians(a + 20)) * 0.026, math.sin(math.radians(a + 20)) * 0.026
            marble.append(tube([(x - c, 0.987, -0.155 - s_), (x + c, 0.987, -0.155 + s_)], 0.005, NICKEL, sides=6))
    # The mirror's frame: turned posts, an arched top and a shelf on brackets.
    for x in (-0.86, 0.86):
        oak.append(lathe([(0, 0), (0.05, 0), (0.05, 0.05), (0.03, 0.07), (0.042, 0.12), (0.03, 0.17), (0.026, 0.2), (0.032, 0.5), (0.026, 0.8), (0.03, 0.83), (0.042, 0.88), (0.03, 0.93), (0.05, 0.95), (0.05, 1.0), (0, 1.0)], OAK, (x, 1.012, -0.14), sides=20))
        oak.append(lathe([(0, 0), (0.035, 0), (0.02, 0.02), (0.04, 0.06), (0.03, 0.1), (0.008, 0.14), (0, 0.15)], OAK, (x, 2.13, -0.14), sides=16))
    oak.append(box((1.9, 0.05, 0.16), (0, 2.01, -0.13), OAK, r=0.01))
    oak.append(box((1.96, 0.07, 0.19), (0, 2.06, -0.125), OAK_DARK, r=0.02))
    oak.append(cut_out([(-0.7, 0)] + [(0.7 * math.cos(math.pi - math.pi * i / 16), 0.05 + 0.2 * math.sin(math.pi * i / 16)) for i in range(17)] + [(0.7, 0)], 0.04, OAK, (0, 2.13, -0.16), r=0.008))
    oak.append(lathe([(0, 0), (0.1, 0), (0.1, 0.01), (0.07, 0.02), (0.05, 0.03), (0, 0.032)], OAK_DARK, (0, 2.24, -0.142), (90, 0, 0), 24))
    oak.append(cut_out(kit.rounded(1.62, 0.98, 0.02), 0.03, OAK_DARK, (0, 1.51, -0.185), r=0.006, holes=[kit.rounded(1.46, 0.84, 0.02)]))
    oak.append(box((1.7, 1.0, 0.012), (0, 1.01, -0.2), OAK_DARK))
    for side in (-0.66, 0.66): # Small shelves for bottles.
        oak.append(box((0.32, 0.018, 0.13), (side, 1.5, -0.115), OAK, r=0.004))
        for d in (-0.12, 0.12):
            oak.append(cut_out([(0, 0), (0.09, 0), (0.05, -0.04), (0.02, -0.1), (0, -0.12)], 0.014, OAK_DARK, (side + d, 1.5, -0.172), (0, -90, 0), r=0.003))
    # Razors on a towel, a mug and brush, a comb jar and a talc shaker.
    linen = kit.sheet((0.34, 0.2), "#e8e2d2 r0.95", (0.42, 0.8965, 0.1), (0, 8, 0), (10, 8))
    kit.rumple(linen, .004, .08, 5)
    kit.modify(linen, "SOLIDIFY", thickness=0.004)
    marble.append(linen)
    for i in range(3):
        z = 0.05 + 0.045 * i
        marble.append(box((0.13, 0.009, 0.014), (0.37, 0.903, z), ("#201a18 r0.3", "#e0d3b0 r0.35", "#4a1c16 r0.35")[i], r=0.004, turn=(0, 8, 0), steps=1))
        marble.append(cut_out([(0, -0.008), (0.12, -0.009), (0.13, 0.002), (0.12, 0.007), (0, 0.005)], 0.0022, NICKEL, (0.43, 0.908, z - 0.008), (90, 8, 0)))
    marble.append(lathe([(0, 0.004), (0.04, 0), (0.046, 0.006), (0.047, 0.07), (0.05, 0.078), (0.046, 0.08), (0.042, 0.07), (0.041, 0.02), (0, 0.015)], PORCELAIN, (-0.36, 0.892, 0.08), sides=24))
    marble.append(tube([(-0.315, 0.955, 0.08), (-0.285, 0.95, 0.08), (-0.285, 0.915, 0.08), (-0.316, 0.91, 0.08)], 0.006, PORCELAIN, sides=8, smooth=3))
    marble.append(lathe([(0.047, 0), (0.048, 0.003), (0.047, 0.006)], BRASS, (-0.36, 0.955, 0.08), sides=24))
    marble.append(lathe([(0, 0), (0.014, 0), (0.017, 0.02), (0.012, 0.04), (0.016, 0.06), (0.016, 0.07), (0, 0.07)], "#d8c9a0 r0.4", (-0.36, 1.05, 0.04), (155, 0, 0), 14))
    marble.append(lathe([(0.013, 0), (0.02, 0.03), (0.017, 0.05), (0, 0.056)], "#3a2c20 r0.95", (-0.36, 0.986, 0.071), (155, 0, 0), 14))
    for i in range(4): # Rolled towels beside the basin.
        marble.append(lathe([(0, -0.14), (0.03, -0.14), (0.036, -0.132), (0.036, 0.132), (0.03, 0.14), (0, 0.14)], "#ece6d8 r0.95", (0.78, 0.93 + 0.062 * (i // 3), 0.02 + 0.073 * (i % 3) + (0.036 if i > 2 else 0)), (0, 0, 90), 16))
        kit.rumple(marble[-1], .003, .04, i)
    kit.shade(oak + marble, .09, .6, 16)
    return {"Backbar": oak + marble}


def barber_chair():
    """A chair of 1904: porcelain and nickel on a round base, red leather, a pump lever. Top is what goes up and down."""
    leather = "#5d1f1a r0.45"
    base = [lathe([(0, 0), (0.33, 0), (0.335, 0.02), (0.32, 0.045), (0.2, 0.075), (0.13, 0.12), (0.11, 0.18), (0.105, 0.3), (0.115, 0.31), (0.115, 0.33), (0, 0.33)], PORCELAIN, sides=40),
            lathe([(0.334, 0), (0.342, 0.005), (0.342, 0.018), (0.334, 0.022)], NICKEL, sides=40), lathe([(0.115, 0), (0.122, 0.006), (0.122, 0.02), (0.1, 0.028), (0, 0.028)], NICKEL, (0, 0.31, 0), sides=28)]
    top = [lathe([(0, 0), (0.075, 0), (0.075, 0.33), (0, 0.33)], NICKEL, (0, 0.15, 0), sides=24),
           lathe([(0.075, 0), (0.1, 0.03), (0.2, 0.07), (0.21, 0.09), (0, 0.09)], PORCELAIN, (0, 0.4, 0), sides=32),
           box((0.56, 0.07, 0.54), (0, 0.475, 0), PORCELAIN, r=0.02)]
    def pad(size, at, turn, rows, columns, seed):
        """A buttoned cushion."""
        w, h, d = size
        thing = box(size, at, leather, r=min(h, d) * 0.4, turn=turn, steps=4)
        return thing
    top.append(pad((0.52, 0.12, 0.52), (0, 0.54, 0.01), (0, 0, 0), 3, 3, 1))
    # The back leans, in a porcelain frame with a crest.
    lean = (-9, 0, 0)
    def back(x, y, z=0.0): # A place on the back from the seat's rear edge.
        a = math.radians(9)
        return (x, 0.6 + y * math.cos(a) - z * math.sin(a), -0.25 - y * math.sin(a) - 0.0 + z * math.cos(a) - 0.0)
    crest = [(-0.27, 0), (-0.27, 0.5), (-0.22, 0.58), (-0.12, 0.6), (0, 0.64), (0.12, 0.6), (0.22, 0.58), (0.27, 0.5), (0.27, 0)]
    top.append(cut_out(crest, 0.05, PORCELAIN, back(0, 0, -0.03), lean, r=0.016))
    at = back(0, 0.03, 0.03)
    top.append(box((0.45, 0.5, 0.09), at, leather, r=0.035, turn=lean, steps=4))
    for r in range(3): # Buttons, and seams between them.
        for c in range(3 if r % 2 == 0 else 2):
            x = (c - (1 if r % 2 == 0 else 0.5)) * 0.14
            top.append(lathe([(0.012, 0), (0.01, 0.006), (0, 0.008)], "#3f1512 r0.4", back(x, 0.13 + 0.14 * r, 0.072), (81, 0, 0), 10))
    # The headrest slides in two rods.
    for x in (-0.06, 0.06):
        top.append(tube([back(x, 0.58, -0.03), back(x, 0.76, -0.03)], 0.007, NICKEL, sides=8))
    top.append(lathe([(0, -0.15), (0.03, -0.15), (0.052, -0.135), (0.055, 0), (0.052, 0.135), (0.03, 0.15), (0, 0.15)], leather, back(0, 0.78, -0.01), (0, 0, 90), 20))
    for d in (-1, 1): # Arms: a scrolled iron side, and a leather pad.
        x = d * 0.32
        side = [(0.24, 0), (0.24, 0.05), (0.2, 0.09), (0.21, 0.15), (0.26, 0.2), (0.26, 0.225), (-0.26, 0.225), (-0.26, 0), (-0.1, 0), (0, -0.035), (0.1, 0)]
        top.append(cut_out(side, 0.036, PORCELAIN, (x, 0.52, 0), (0, -90, 0), r=0.01, holes=[kit.circle(0.052, 0.09, 0.115, 20), kit.circle(0.052, -0.06, 0.115, 20), kit.circle(0.03, -0.19, 0.115, 16)]))
        top.append(box((0.085, 0.045, 0.42), (x, 0.742, 0.02), leather, r=0.02, steps=3))
        top.append(lathe([(0, 0), (0.045, 0), (0.045, 0.01), (0.03, 0.016), (0, 0.018)], NICKEL, (x + d * 0.018, 0.58, 0.16), (0, 0, -90 * d), 18))
    # The footrest, a nickel grille on two curved irons.
    for x in (-0.17, 0.17):
        top.append(tube([(x, 0.5, 0.24), (x, 0.44, 0.33), (x, 0.3, 0.38), (x, 0.17, 0.46), (x, 0.17, 0.62)], 0.014, NICKEL, smooth=4, sides=10))
    top.append(cut_out(kit.rounded(0.44, 0.24, 0.03), 0.018, NICKEL, (0, 0.19, 0.56), (72, 0, 0), r=0.005, holes=[kit.rounded(0.034, 0.17, 0.014, -0.15 + 0.06 * i, 0) for i in range(6)]))
    lever = [tube([(0, 0, 0), (0.05, 0.05, 0.01), (0.07, 0.2, 0.03), (0.075, 0.42, 0.05)], 0.011, NICKEL, smooth=4), lathe([(0, 0), (0.014, 0), (0.024, 0.03), (0.02, 0.06), (0, 0.068)], PORCELAIN, (0.0755, 0.41, 0.049), (6, 0, 0), 16),
             lathe([(0, -0.02), (0.022, -0.02), (0.022, 0.02), (0, 0.02)], NICKEL, (0, 0, 0), (0, 0, 90), 14)]
    kit.shade(base, .1, .5)
    kit.shade(top, .1, .6)
    return {"Base": base, "Top": top, "Lever": lever}


def inspection_lamp():
    """A carbon arc lamp on a wall arm. Arm stands still on the wall at z 0. Head's origin is its pivot."""
    green = "#34443a r0.45 m0.1"
    arm = [box((0.24, 0.4, 0.025), (0, -0.32, 0.0125), green, r=0.008), tube([(0, -0.24, 0.02), (0, -0.24, 0.3), (0, -0.2, 0.36), (0, -0.09, 0.36)], 0.02, green, smooth=4), tube([(0, 0.02, 0.02), (0, -0.14, 0.16), (0, -0.22, 0.24)], 0.011, green, smooth=3),
           lathe([(0, 0), (0.05, 0), (0.05, 0.02), (0.03, 0.03), (0, 0.03)], BRASS, (0, -0.11, 0.36), sides=24)]
    for x in (-0.09, 0.09):
        for y in (-0.29, 0.05):
            arm.append(lathe([(0, 0), (0.014, 0), (0.014, 0.01), (0, 0.012)], BRASS, (x, y, 0.025), (90, 0, 0), 6))
    head = [lathe([(0, -0.2), (0.06, -0.2), (0.12, -0.18), (0.15, -0.13), (0.155, 0.12), (0.17, 0.125), (0.17, 0.155), (0.155, 0.16), (0.14, 0.155), (0.135, 0.1), (0.06, -0.06), (0, -0.08)], green, turn=(90, 0, 0), sides=36),
            lathe([(0.158, 0), (0.176, 0.004), (0.176, 0.026), (0.158, 0.03)], BRASS, (0, 0, 0.125), (90, 0, 0), 36), lathe([(0.03, 0), (0.036, 0.02), (0.036, 0.05), (0.06, 0.055), (0.06, 0.07), (0, 0.085)], green, (0, 0.14, -0.06), sides=20),
            tube([(-0.05, 0.03, -0.18), (-0.05, 0.05, -0.27), (0.05, 0.05, -0.27), (0.05, 0.03, -0.18)], 0.011, "#4a2c19 r0.4", smooth=3)]
    for d in (-1, 1):
        head += [tube([(0, -0.18, 0), (0.19 * d, -0.13, 0), (0.19 * d, 0, 0)], 0.012, green, smooth=3), lathe([(0, 0), (0.028, 0), (0.028, 0.012), (0.014, 0.02), (0.014, 0.03), (0, 0.03)], BRASS, (0.18 * d, 0, 0), (0, 0, -90 * d), 14)]
    kit.shade(arm + head, .07, .5)
    return {"Arm": arm, "Head": head}


def company_model():
    """The company's model of the line, on a table: the towns, the river and the tower. The origin is on the floor under its middle."""
    from basement_subway_kit import STRAIGHT, track_length, track_point
    dice = random.Random(1904)
    top, scale = 0.86, 1.42 / 172.0
    def there(x, z): # From the floor's plan to the table.
        return (x - 122) * scale, (z - 35) * scale * 2.2
    line = [there(*track_point(s)[:2]) for s in range(10, 332, 2)]
    table = []
    ring8 = lambda r, a=22.5: [(r * math.cos(math.radians(a + 45 * i)) / math.cos(math.radians(22.5)), r * math.sin(math.radians(a + 45 * i)) / math.cos(math.radians(22.5))) for i in range(8)]
    def slab8(r, high, y, paint, r_=0.006):
        table.append(cut_out(ring8(r), high, paint, (0, y + high / 2, 0), (90, 0, 0), r=r_))
    slab8(1.42, 0.1, 0, OAK_DARK)
    slab8(1.36, 0.6, 0.1, OAK)
    slab8(1.62, 0.05, 0.7, OAK_DARK, 0.012)
    slab8(1.7, 0.08, 0.75, OAK, 0.02)
    for i in range(8): # Panels, corner posts and brackets.
        a = math.radians(45 * i)
        c, s_ = math.cos(a), math.sin(a)
        turn = (0, 90 - 45 * i, 0)
        if i != 2: # The drawer is there.
            table.append(box((0.92, 0.46, 0.03), (1.355 * c, 0.17, 1.355 * s_), OAK_DARK, r=0.012, turn=turn))
            table.append(box((0.8, 0.34, 0.03), (1.366 * c, 0.23, 1.366 * s_), OAK, r=0.014, turn=turn))
        a += math.radians(22.5)
        c, s_ = math.cos(a), math.sin(a)
        table.append(lathe([(0, 0), (0.075, 0), (0.075, 0.08), (0.05, 0.1), (0.062, 0.14), (0.046, 0.2), (0.05, 0.4), (0.044, 0.55), (0.06, 0.6), (0.06, 0.68), (0, 0.68)], OAK_DARK, (1.47 * c, 0.02, 1.47 * s_), sides=20))
    # A brass rail round the top.
    rim = [(1.63 * math.cos(math.radians(22.5 + 45 * i)) / math.cos(math.radians(22.5)), top + 0.07, 1.63 * math.sin(math.radians(22.5 + 45 * i)) / math.cos(math.radians(22.5))) for i in range(9)]
    for a, c in zip(rim, rim[1:]):
        table.append(tube([a, c], 0.011, BRASS))
        for t in (0, 0.5):
            table.append(lathe([(0, 0), (0.016, 0), (0.008, 0.01), (0.008, 0.06), (0.014, 0.068), (0.014, 0.08), (0, 0.084)], BRASS, (a[0] + (c[0] - a[0]) * t, top - 0.032, a[2] + (c[2] - a[2]) * t), sides=10))
    # Land and water inside a circle.
    edge = 1.5
    city = [lathe([(0, 0), (edge, 0), (edge, 0.012), (0, 0.012)], "#1f3a44 r0.12", (0, top - 0.04, 0), sides=64), lathe([(edge, 0), (edge + 0.05, 0), (edge + 0.05, 0.03), (edge + 0.035, 0.036), (edge, 0.03)], BRASS, (0, top - 0.04, 0), sides=64)]
    west, _ = there(203, 0)
    east, _ = there(223, 0)
    coast = lambda x: 0.72 + 0.09 * math.sin(x * 5.1) + 0.05 * math.sin(x * 11.7) # South of this is harbor.
    bank = lambda z, side: (west if side < 0 else east) + 0.03 * math.sin(z * 6.0 + side) - side * 0.02 * z
    def land(side):
        shore = []
        if side < 0:
            n = 40
            start = math.asin(min(1, coast(-1.3) / (edge - 0.03)))
            zs = [i / 24 for i in range(25)]
            x_bank = bank(0, -1)
            for i in range(41): # The south shore, from west to the river's mouth.
                x = -1.31 + (x_bank + 1.31) * i / 40
                shore.append((x, min(coast(x), math.sqrt(max(0, (edge - 0.03) ** 2 - x * x)))))
            z0 = shore[-1][1]
            for i in range(1, 41):
                z = z0 + (-1.05 - z0) * i / 40
                shore.append((bank(z, -1), z))
            a0 = math.atan2(shore[-1][1], shore[-1][0])
            a1 = math.atan2(shore[0][1], shore[0][0]) - math.tau
        else:
            for i in range(41):
                z = -0.86 + (0.66 + 0.86) * i / 40
                shore.append((bank(z, 1), z))
            z0 = shore[-1][1]
            a0 = math.atan2(0.42, edge - 0.03)
            end = ((edge - 0.03) * math.cos(a0), (edge - 0.03) * math.sin(a0))
            for i in range(1, 12):
                t = i / 12
                shore.append((shore[40][0] + (end[0] - shore[40][0]) * t, z0 + (end[1] - z0) * t + 0.03 * math.sin(t * 9)))
            a1 = math.atan2(shore[0][1], shore[0][0])
        r = min(edge - 0.03, 99)
        n = 50
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            shore.append((r * math.cos(a), r * math.sin(a)))
        return shore
    lands = [land(-1), land(1)]
    for i, outline in enumerate(lands):
        ground = cut_out(outline, 0.02, "#a79a76 r0.9", (0, top - 0.02, 0), (90, 0, 0), r=0.004)
        city.append(kit.tint(ground, lambda at, color: color.lerp(kit.Vector(kit._linear("#6d7850")), max(0.0, min(1.0, 0.5 + 1.4 * kit.noise.noise(at * 3.1))))))
    def inside(x, z, outline):
        hit = False
        for (x0, z0), (x1, z1) in zip(outline, outline[1:] + outline[:1]):
            if (z0 > z) != (z1 > z) and x < (x1 - x0) * (z - z0) / (z1 - z0) + x0:
                hit = not hit
        return hit
    def on_land(x, z, room):
        return any(all(inside(x + a, z + c, o) for a in (-room, room) for c in (-room, room)) for o in lands)
    ground = top - 0.01
    windows = []
    tower = there(0, 2)
    # Streets of houses, lower toward the edges.
    town = Blocks_()
    step = 0.074
    for i in range(-20, 21):
        for k in range(-20, 21):
            x, z = i * step + (0.012 if k % 2 else 0), k * step
            wide, deep = dice.uniform(0.036, 0.056), dice.uniform(0.036, 0.056)
            if not on_land(x, z, 0.04) or min(math.hypot(x - a, z - c) for a, c in line) < 0.055 or math.hypot(x - tower[0], z - tower[1]) < 0.2 or dice.random() < 0.14:
                continue
            near = max(0.0, 1 - math.hypot(x - tower[0], z - tower[1]) / 1.1)
            high = dice.uniform(0.025, 0.05) + 0.13 * near * dice.random() ** 1.5
            paint = dice.choice(["#8a4b36", "#9c8a68", "#b9ab8d", "#7a5a42", "#a8765a", "#c4b899"]) + " r0.85"
            town.box((wide, high, deep), (x, ground, z), paint)
            if high > 0.075:
                town.box((wide * 0.55, 0.012, deep * 0.55), (x, ground + high, z), "#5a4a3c")
            else: # A pitched roof.
                town.roof(wide + 0.004, 0.016, deep + 0.004, (x, ground + high, z), dice.choice(["#4a4440", "#6a3a2c", "#54604e"]))
            windows.append([round(v, 4) for v in (x, ground, z, wide, high, deep)])
    for i in range(90): # Trees.
        x, z = dice.uniform(-1.4, 1.4), dice.uniform(-1.4, 1.0)
        if on_land(x, z, 0.012) and min(math.hypot(x - a, z - c) for a, c in line) > 0.03 and all(abs(x - w[0]) > w[3] / 2 + 0.008 or abs(z - w[2]) > w[5] / 2 + 0.008 for w in windows) and math.hypot(x - tower[0], z - tower[1]) > 0.1:
            for turn in (0.0, 0.8): # Two pointed roofs crossed.
                town.roof(0.016 + turn * 0.002, 0.026, 0.015, (x + turn * 0.004, ground, z - turn * 0.003), "#4c6238")
    # The tower at its full height, with setbacks.
    y = ground
    for wide, high in ((0.15, 0.06), (0.112, 0.2), (0.094, 0.24), (0.074, 0.2), (0.052, 0.12), (0.03, 0.06)):
        town.box((wide, high, wide), (tower[0], y, tower[1]), "#cbbd9c")
        n = max(2, int(wide / 0.013))
        for k in range(n):
            o = -wide / 2 + wide * (k + 0.5) / n
            for a, c in ((o, wide / 2), (o, -wide / 2), (wide / 2, o), (-wide / 2, o)):
                town.box((0.0045, high - 0.004, 0.0045), (tower[0] + a, y, tower[1] + c), "#e2d8bd")
        windows.append([round(v, 4) for v in (tower[0], y, tower[1], wide + 0.005, high, wide + 0.005)])
        y += high
    city.append(lathe([(0.012, 0), (0.008, 0.02), (0.002, 0.03), (0.0015, 0.09), (0, 0.092)], BRASS, (tower[0], y, tower[1]), sides=10))
    city.append(town.made())
    # The line, laid in brass, and its three stations.
    for a, c in ((-0.007, 0), (0.007, 0)):
        city.append(tube([(x, ground + 0.002, z + a) for x, z in line], 0.0022, BRASS, sides=5))
    city.append(tube([(x, ground - 0.001, z) for x, z in line], 0.012, "#3a332b r0.9", sides=6))
    stations = {}
    for name, x, z in (("larkspur", 10, 20.5), ("tallow", 185, 42), ("harbor", 267, 42)):
        a, c = there(x, z)
        c -= 0.02
        city.append(box((0.15, 0.007, 0.03), (a, ground, c), "#d9d3c6 r0.4", r=0.0015, steps=1))
        for k in range(5):
            city.append(box((0.003, 0.018, 0.003), (a - 0.06 + 0.03 * k, ground + 0.006, c), "#33191a r0.5"))
        city.append(box((0.146, 0.004, 0.034), (a, ground + 0.024, c), "#571b17 r0.5", r=0.001, steps=1))
        stations[name] = [round(a, 4), round(ground + 0.02, 4), round(c, 4)]
    # Piers in the harbor.
    for i in range(6):
        x = -0.75 + 0.2 * i
        z = coast(x)
        city.append(box((0.022, 0.008, 0.13), (x, top - 0.026, z + 0.05), "#5c4632 r0.9", r=0.001, steps=1))
    car = [box((0.05, 0.009, 0.011), (0, 0.004, 0), "#7a1c17 r0.35", r=0.001, steps=1), box((0.05, 0.004, 0.011), (0, 0.013, 0), "#ffcf8a r0.4 g2"), box((0.052, 0.003, 0.012), (0, 0.017, 0), "#2b2622 r0.7", r=0.001, steps=1), box((0.05, 0.0025, 0.006), (0, 0.02, 0), "#2b2622 r0.7", r=0.001, steps=1)]
    ferry = [cut_out([(-0.03, -0.008), (0.03, -0.008), (0.038, 0), (0.03, 0.008), (-0.03, 0.008), (-0.038, 0)], 0.008, "#e2d8bd r0.6", (0, 0.002, 0), (90, 0, 0)), box((0.04, 0.007, 0.01), (0, 0.006, 0), "#e2d8bd r0.6"), box((0.044, 0.002, 0.013), (0, 0.013, 0), "#571b17 r0.6"), lathe([(0, 0), (0.0025, 0), (0.0025, 0.014), (0, 0.014)], "#201a18 r0.7", (0, 0.014, 0), sides=8)]
    kit.shade(table, .12, .55, 16)
    kit.shade(city, .05, .6, 10)
    Path(kit.ROOT / "data/basement_subway/model.json").write_text(json.dumps({
        "about": "Written by tools/subway/models.py: the houses with windows on the company's model (middle x, foot, z, then width, height, depth), the line and the stations, in meters from the floor under the table's middle.",
        "scale": [round(scale, 6), round(scale * 2.2, 6)], "middle": [122, 35], "rails": round(ground + 0.0045, 4), "water": round(top - 0.028, 4), "stations": stations, "houses": windows}, separators=(",", ":")) + "\n")
    return {"Table": table, "City": city, "Car": car, "Ferry": ferry}


ALL = {f.__name__: f for f in (wheelset, river_column, larkspur, backbar, barber_chair, inspection_lamp, company_model)}
VIEWS = {"wheelset": ((1.1, .5, 1.6), (0, 0, 0)), "river_column": ((3, 4.4, 5), (0, 4.2, 0)), "larkspur": ((.9, 1.0, 1.4), (0, .6, 0)), "backbar": ((.9, 1.8, 2.4), (0, 1.1, 0)), "barber_chair": ((1.4, 1.5, 1.8), (0, .7, 0)),
         "inspection_lamp": ((.7, .3, 1.0), (0, 0, .2)), "company_model": ((.5, 2.3, 2.6), (0, .8, 0))}

if __name__ == "__main__":
    wanted = [a for a in sys.argv[1:] if a in ALL] or list(ALL)
    for name in wanted:
        kit.start()
        nodes = ALL[name]()
        if "--look" in sys.argv:
            kit.look(f"{sys.argv[sys.argv.index('--look') + 1]}/{name}.png", *VIEWS[name], (720, 640), 38 if name != "river_column" else 26)
        else:
            kit.export(f"art/models/subway_{name}/{name}.glb", nodes, baked=name in ("river_column", "larkspur", "backbar", "wheelset", "company_model", "inspection_lamp"))
