#!/usr/bin/env python3
"""Shapes what the restaurant's people use and keep: aprons, gloves, sacks, corks, logs, a bed, lilies, a mechanical bird.

  tools/assets/rest_things.py    Makes art/models/rest_things

It works as tools/assets/jazz_things.py does, and shares its shapes: every thing is one part with one surface.
"""
import sys

sys.argv = sys.argv[:1] + ["nothing"] # Or hotel_flowers makes its own flowers as it is read
import hotel_flowers
from jazz_things import *

PLUM, ROSE, CREAM, LEAF = "#8a3f6c", "#e6c3cf", "#f3ead6", "#4d6b3c"


def apron():
    """A waiter's long apron on a hook, facing +Z. The hook is at the origin."""
    def at(u, v, back=0):
        down = 1 - v
        wide = 0.045 + 0.13 * ease(0, 0.28, down) + 0.045 * down
        a = (u - 0.5) * 2
        deep = 0.004 + 0.015 * ease(0, 0.3, down)
        z = deep * math.cos(a * math.pi * 3 + 0.6 * math.sin(down * 4)) + 0.018 * (1 - a * a)
        return [a * wide / 2 + 0.004 * math.sin(down * 9 + a * 3), -0.015 - 0.92 * down - 0.012 * a * a * down + 0.03 * v * v * (1 - a * a), z + 0.012]
    sheet = grid(28, 9, at)
    solid = sheet.modifiers.new("t", "SOLIDIFY")
    solid.thickness = 0.004
    apply(sheet)
    cloth = tint(sheet, lambda p, n: mix("#efe9da", "#b5ad9a", 0.5 * (1 - speck((p.x, p.y * 0.2, p.z), 0.03))), 0.95)
    loop = tint(tube([[-0.02, -0.03, 0.02], [-0.008, 0.004, 0.012], [0.008, 0.004, 0.012], [0.02, -0.03, 0.02]], 0.004, 5, steps=3), "#e0d9c6", 0.95)
    ties = [tint(tube([[s * 0.03, -0.1, 0.036], [s * 0.062, -0.24, 0.046], [s * 0.05, -0.42, 0.05], [s * 0.066, -0.58 + 0.05 * s, 0.047]], 0.0038, 5, steps=3), "#e0d9c6", 0.95) for s in (-1, 1)]
    part("Apron", cloth, loop, *ties)


def folded_gloves():
    """A pair of white cotton gloves lying one on the other, fingers to +Z, 0.2 long."""
    made = []
    for k in range(2):
        joints = [[0, 0, -0.085, 0.031], [0, 0, -0.045, 0.029], [0, 0, 0.0, 0.034], [0, 0, 0.022, 0.034]]
        bones = [(0, 1), (1, 2), (2, 3)]
        for i, (x, long) in enumerate(((0.028, 0.058), (0.01, 0.07), (-0.009, 0.066), (-0.027, 0.05))):
            n = len(joints)
            joints += [[x, 0, 0.04, 0.0105], [x * 1.1, 0, 0.04 + long * 0.55, 0.0095], [x * 1.16, 0, 0.04 + long, 0.0075]]
            bones += [(3, n), (n, n + 1), (n + 1, n + 2)]
        n = len(joints)
        joints += [[0.04, 0, -0.012, 0.012], [0.055, 0, 0.016, 0.01], [0.062, 0, 0.04, 0.0075]]
        bones += [(2, n), (n, n + 1), (n + 1, n + 2)]
        one = hand(joints, bones, "#f6f3ea", 0.95, 0.3, 520)
        low = min(v.co.y for v in one.data.vertices)
        made.append(place(one, [0.004 * k, 0.0145 * k - low, -0.004 * k], [0, 5 * k, 0]))
        for x in (-0.012, 0, 0.012): # Three lines of stitching
            made.append(place(tint(tube([[x, 0, -0.03], [x * 1.1, 0, 0.024]], 0.0012, 4, steps=1), "#d6d0c0", 0.95), [0.004 * k, 0.0145 * k + 0.0205, -0.004 * k], [0, 5 * k, 0]))
    part("Gloves", *made)


def bowler():
    """A bowler hat standing on its brim, its front to +Z."""
    rings = []
    for r_, y in ((0.118, 0.014), (0.128, 0.024), (0.132, 0.03), (0.126, 0.028), (0.112, 0.014), (0.092, 0.01), (0.086, 0.016), (0.085, 0.05), (0.081, 0.08), (0.068, 0.106), (0.046, 0.121), (0.02, 0.127), (0.003, 0.128)):
        rings.append([[r_ * math.sin(-math.tau * i / 28) * 0.93, y + (r_ > 0.1) * 0.014 * (abs(math.sin(math.tau * i / 28)) - 0.6) - 0.002 * (r_ > 0.1), r_ * math.cos(-math.tau * i / 28) * 1.1] for i in range(28)])
    band = [[[0.0882 * math.sin(-math.tau * i / 28) * 0.93, y, 0.0882 * math.cos(-math.tau * i / 28) * 1.1] for i in range(28)] for y in (0.013, 0.04)]
    made = [tint(loft(rings, smooth=70), "#1b191f", 0.8), tint(loft(band, caps=False, smooth=70), "#0d0c0f", 0.8), tint(box([0.006, 0.026, 0.03], [0.0825, 0.013, 0], 0.002, 1), "#0d0c0f", 0.8)]
    low = min(v.co.y for v in made[0].data.vertices)
    for thing in made:
        for v in thing.data.vertices:
            v.co.y -= low
    part("Bowler", *made)


def log(long, radius, bark, seed):
    """A sawn log along X, with its middle at the origin."""
    rings = []
    for j in range(9):
        x = -long / 2 + long * j / 8
        rings.append([[x, radius * (1 + 0.13 * noise.noise(Vector((math.cos(a) * 2.2, x * 5, math.sin(a) * 2.2 + seed))) + 0.05 * math.sin(a * 9 + 3 * noise.noise(Vector((x * 8, seed, 0))))) * math.cos(a), radius * (1 + 0.13 * noise.noise(Vector((math.cos(a) * 2.2, x * 5, math.sin(a) * 2.2 + seed))) + 0.05 * math.sin(a * 9)) * math.sin(a)] for a in (math.tau * i / 22 for i in range(22))])
    skin_ = loft(rings, caps=False, smooth=40)
    kit._outward(skin_)
    if sum(f.normal.dot(Vector((0, f.center.y, f.center.z))) for f in skin_.data.polygons) < 0:
        for f in skin_.data.polygons:
            f.flip()
    made = [tint(skin_, lambda p, n: mix(mix(bark, "#000000", 0.55), mix(bark, "#c8b088", 0.35), speck((p.x * 0.35, p.y, p.z), 0.011, seed)), 0.95)]
    for ring, s in ((rings[0], -1), (rings[-1], 1)): # Its sawn ends, with their rings
        points = [[ring[0][0], 0, 0]]
        for q in (0.3, 0.55, 0.78, 0.93, 1.0):
            points += [[ring[0][0] + s * 0.0005, p[1] * q, p[2] * q] for p in ring]
        n = len(ring)
        faces = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n, 1 + k * n + (i + 1) % n) for k in range(4) for i in range(n)]
        end = mesh(points, faces, "end")
        end.data.update()
        for f in end.data.polygons:
            if f.normal.x * s < 0:
                f.flip()
        made.append(tint(end, lambda p, n: mix("#c39a62", "#8d6536", 0.6 * (math.sin(math.hypot(p.y, p.z) / radius * 24) > 0.1) + 0.4 * ease(0.88, 1.0, math.hypot(p.y, p.z) / radius)), 0.95))
    return made


def round_basket(r0, r1, high, color):
    wall = lambda t: round_ring(r0 + (r1 - r0) * t, 0.004 + high * t, 40)
    lining = loft([round_ring(r0 + (r1 - r0) * t - 0.004, 0.006 + high * t, 40) for t in (0.0, 1.0)], caps=False, smooth=80)
    for f in lining.data.polygons: # Seen from inside
        if f.normal.x * f.center.x + f.normal.z * f.center.z > 0:
            f.flip()
    tint(lining, mix(color, "#2a1a0c", 0.55), 0.95)
    rim = round_ring(r1 + 0.001, high + 0.006, 40)
    return [woven(wall, max(6, int(high / 0.028)), 40, high, color), rope_rim(rim, 0.009, mix(color, "#3a2410", 0.15)), lining, tint(lathe([[0, 0], [r0, 0], [r0, 0.012], [0, 0.012]], sides=20), mix(color, "#2a1a0c", 0.4), 0.95)]


def logs():
    """A wicker basket of three logs, 0.4 across."""
    made = round_basket(0.16, 0.198, 0.262, "#a87c45")
    for (x, y, z), turn, r_, bark, long in (((0.0, 0.215, -0.065), [0, 14, 7], 0.052, "#8a6748", 0.25), ((0.0, 0.21, 0.065), [0, -12, -6], 0.055, "#97754f", 0.25), ((0.0, 0.312, 0.0), [0, 62, 9], 0.05, "#7b5b40", 0.38)):
        for piece in log(long, r_, bark, x * 90 + z * 40):
            made.append(place(piece, [x, y, z], turn))
    part("LogBasket", *made)


def corks():
    """A basket of pulled corks, 0.41 across."""
    made = round_basket(0.17, 0.197, 0.3, "#a87c45")
    made.append(tint(lathe([[0, 0.2], [0.184, 0.2], [0.18, 0.21], [0, 0.236]], sides=20), "#7d5a36", 0.95))
    for i in range(48):
        a, r_ = i * 2.4, 0.162 * math.sqrt((i % 24 + 0.5) / 24)
        long, thick = R(0.04, 0.047), R(0.0108, 0.0122)
        cork = lathe([[0, 0], [thick * 0.92, 0], [thick, 0.003], [thick * 1.06, long - 0.003], [thick, long], [0, long]], [0, 0, 0], 8)
        for v in cork.data.vertices:
            v.co.y -= long / 2
        red = i % 3 == 0
        tint(cork, lambda p, n: mix("#6a2136" if red else "#b8905c", "#c99d68", ease(-long / 2, -long / 2 + 0.006, p.y)) if p.y < -long / 2 + 0.005 else mix("#c99d68", "#7e5a34", 0.55 * (speck(p, 0.006, i) > 0.62)), 0.95)
        made.append(place(cork, [r_ * math.cos(a), 0.226 + 0.019 * (i // 24) + 0.024 * (1 - r_ / 0.17), r_ * math.sin(a)], [R(55, 125), R(0, 360), R(-20, 20)]))
    part("CorkBasket", *made)


def petal(at, long, wide, bow, spin, color, throat):
    """One petal of a lily, bowing out from the flower's middle. `at` is its frame, from `along`."""
    c, s_ = math.cos(spin), math.sin(spin)
    points = []
    for j in range(6):
        v = j / 5
        out, up = long * (0.1 + 0.62 * v ** 1.7 + bow * v ** 4), long * (0.95 * v - 0.42 * v ** 4)
        half = wide * math.sin(math.pi * min(0.97, 0.12 + 0.8 * v)) ** 0.9
        for u in (-1, 0, 1):
            x = u * half
            lift = 0.18 * half * abs(u)
            points.append(at((out - lift * 0.4) * c - x * s_, up + lift, (out - lift * 0.4) * s_ + x * c))
    one = mesh(points, [(j * 3 + k, j * 3 + k + 1, j * 3 + k + 4, j * 3 + k + 3) for j in range(5) for k in (0, 1)], "petal", 80)
    middle, tip = at(0, 0, 0), (Vector(at(0, 1, 0)) - Vector(at(0, 0, 0)))
    return tint(one, lambda p, n: mix(throat, color, ease(0.1, 0.6, (Vector(p) - Vector(middle)).length / long)), 0.6)


def lily(at, way, size, color, open_=1.0):
    florist = hotel_flowers
    frame = florist.along(at, way, 1.0, R(0, 6))
    made = []
    for k in range(6):
        made.append(petal(frame, size * (0.62 if k % 2 else 0.6), size * (0.15 if k % 2 else 0.115), 0.32 * open_, math.tau * k / 6, color, mix(color, "#9aa84c", 0.6)))
    for k in range(4): # Stamens
        a = math.tau * k / 4
        x, z = math.cos(a) * size * 0.1, math.sin(a) * size * 0.1
        made.append(tint(tube([frame(0, size * 0.04, 0), frame(x, size * 0.44, z)], size * 0.007, 3, steps=1, caps=False), "#cdd29a", 0.6))
        made.append(tint(ball([size * 0.03, size * 0.035, size * 0.07], frame(x, size * 0.45, z), 4, 3), "#8a4a1c", 0.6))
    return made


def lilies(name, count, wide, high, size, leaves, stem=0.004, seed=0):
    """A bouquet that leans out from the origin, `high` tall and twice `wide` across."""
    florist = hotel_flowers
    made, colors = [], (CREAM, ROSE, PLUM)
    for i in range(count):
        a = i * 2.39996 + seed
        lean = wide * math.sqrt((i + 0.4) / count)
        up = high * (1 - 0.5 * (lean / wide) ** 2) * (0.92 + 0.08 * math.sin(i * 5.1 + seed))
        tip = Vector((lean * math.cos(a), up, lean * math.sin(a)))
        way = Vector((tip.x * 1.25, high * 0.55, tip.z * 1.25))
        made.append(tint(tube([[tip.x * 0.08, -0.04 * high, tip.z * 0.08], [tip.x * 0.4, up * 0.6, tip.z * 0.4], tip], stem, 5, steps=3, caps=False), LEAF, 0.6))
        if i % 5 == 4: # A bud
            bud = lathe([[0, 0], [size * 0.07, size * 0.06], [size * 0.1, size * 0.25], [size * 0.06, size * 0.48], [0, size * 0.56]], [0, 0, 0], 8)
            tint(bud, lambda p, n: mix("#9fb060", colors[i % 3], ease(0.1, 0.5, p.y / size)), 0.6)
            turn = Vector((0, 1, 0)).rotation_difference(way.normalized())
            for v in bud.data.vertices:
                v.co = turn @ v.co + tip
            made.append(bud)
        else:
            made += lily(tip, way, size * R(0.9, 1.08), colors[i % 3], R(0.6, 1.1))
    for i in range(leaves):
        a = i * 2.39996 + 1.3 + seed
        lean, up = wide * R(0.5, 1.0), high * R(0.2, 0.62)
        root = [lean * 0.25 * math.cos(a), up * 0.7, lean * 0.25 * math.sin(a)]
        leaf = florist.blade(root, [math.cos(a) * lean, high * 0.35, math.sin(a) * lean], size * R(1.2, 1.7), size * 0.24, 0.5, 0.3, droop=0.3)
        made.append(tint(leaf, lambda p, n: mix("#33552f", "#5d8450", speck(p, size * 0.2, i)), 0.6))
    for thing in made:
        paint(thing, "#ffffff", 0.6, fit="keep")
    part(name, *made)


def bird():
    """A mechanical nightingale in parts, each turning about its origin: body, head (without a bill), wing (the left one), tail.
    It faces +Z, its body 0.088 long."""
    BLUE, DEEP, PALE, GOLD = "#1f6f78", "#154f58", "#3d9aa0", "#c98a3e"
    rings = []
    for t, w, h, lift in ((-1.0, 0.004, 0.003, 0.0), (-0.85, 0.011, 0.009, 0.0), (-0.55, 0.019, 0.018, -0.002), (-0.1, 0.0252, 0.027, -0.004), (0.3, 0.025, 0.0275, -0.002), (0.62, 0.0205, 0.022, 0.004), (0.85, 0.0145, 0.015, 0.0095), (0.97, 0.009, 0.009, 0.0125), (1.0, 0.002, 0.002, 0.013)):
        rings.append([[w * math.sin(a), h * math.cos(a) + lift, 0.045 * t] for a in (math.tau * i / 18 for i in range(18))])
    body = loft(rings, smooth=80)
    kit._outward(body)

    def feathered(p, n):
        front = ease(-0.01, 0.02, p.z) * ease(0.004, -0.006, p.y)
        rows = 0.5 + 0.5 * math.sin(p.z * 900 + 3 * abs(math.sin(math.atan2(p.x, p.y) * 5)))
        return mix(mix(DEEP, BLUE, 0.5 + 0.5 * rows), mix(GOLD, "#e0b060", rows), front)
    tint(finer(body, 1), feathered, 0.35, 0.3)
    place(body, [0, 0, 0], [-26, 0, 0])
    part("BirdBody", body)
    head = ball([0.036, 0.034, 0.038], sides=16, rings=11)
    tint(head, lambda p, n: mix(DEEP if p.y > 0.006 else GOLD if p.y < -0.003 and p.z > 0 else BLUE, PALE, 0.25 * speck(p, 0.004)), 0.35, 0.3)

    def rim(s, a): # A gold ring round each eye, lying on the head
        y, z = 0.005 + 0.0046 * math.sin(a), 0.008 + 0.0046 * math.cos(a)
        return [s * (0.018 * math.sqrt(1 - (y / 0.017) ** 2 - (z / 0.019) ** 2) + 0.0003), y, z]
    lids = [tint(tube([rim(s, math.tau * k / 10) for k in range(10)], 0.0009, 4, True, steps=1), GOLD, 0.35, 0.3) for s in (-1, 1)]
    crest = [tint(ball([0.004, 0.004, 0.02], [x, 0.0148 - abs(x) * 0.3, -0.006], 6, 5, [18, 0, 0]), PALE, 0.35, 0.3) for x in (-0.004, 0, 0.004)]
    part("BirdHead", head, *lids, *crest)
    feathers = [] # Three rows, the long ones lowest and outermost behind.
    for row, (count, long, wide, y0, tone) in enumerate(((5, 0.052, 0.0072, -0.012, DEEP), (5, 0.034, 0.0075, -0.004, BLUE), (4, 0.02, 0.008, 0.004, PALE))):
        for i in range(count):
            u = i / (count - 1)
            y, z = y0 - 0.008 * (1 - u) + 0.006 * u, 0.012 - 0.016 * u
            a = math.radians(-6 - 16 * u)
            one = ball([0.0028, wide, long * (0.72 + 0.28 * u)], sides=6, rings=5)
            place(one, [0.0012 * row + 0.0006 * (i % 2), y - math.sin(-a) * long * -0.2, z - long * 0.42], [math.degrees(a) * -0.5, -5, 0])
            feathers.append(tint(one, lambda p, n, tone=tone, z=z: mix(tone, "#0f3a42", 0.5 * (p.z < z - long * 0.6)), 0.35, 0.3))
    part("BirdWing", *feathers)
    fan = []
    for i in range(5):
        one = ball([0.0105, 0.0022, 0.062 - 0.004 * abs(i - 2)], sides=6, rings=6)
        place(one, [(i - 2) * 0.0022, 0.0009 * (2 - abs(i - 2)), -0.028], [0, (i - 2) * -9, 0])
        fan.append(tint(one, lambda p, n, i=i: mix(DEEP, PALE if i % 2 else BLUE, 0.35 + 0.4 * (p.z < -0.045)), 0.35, 0.3))
    part("BirdTail", *fan)


if __name__ == "__main__":
    start(4)
    apron()
    folded_gloves()
    bowler()
    logs()
    corks()
    sack("FlourA", 0.4, 0.56, 0.38, "#e8dcc4", 3)
    sack("FlourB", 0.38, 0.52, 0.36, "#dccdb0", 5)
    sack("FlourC", 0.34, 0.44, 0.32, "#eee6d4", 8)
    spread("Bedspread", 1.45, 0.82, 0.15, 0.15, "#1f6468", "#ece6d6")
    pillow("BedPillow", 0.42, 0.13, 0.6, "#ece6d6")
    lilies("LiliesGrand", 24, 0.56, 0.92, 0.24, 26, 0.0055)
    lilies("LiliesTable", 6, 0.075, 0.105, 0.075, 7, 0.0016, 2)
    bird()
    finish("rest_things", "Aprons, gloves, sacks, corks, logs, bedding, lilies and a mechanical bird for the restaurant")
