#!/usr/bin/env python3
"""Builds B13 of the new Inferno, a casino of about 1931 with its strongroom, in art/models/inferno_b13/.

  ~/.cache/skyrise-tools/blender/bin/python tools/inferno/b13_models.py [halls things wheel vault] [--look]

halls.glb    paneling, ceilings and columns, in the level's own coordinates
vault.glb    the round door, its front and what lines the strongroom, in the level's own coordinates
wheel.glb    the great wheel, facing +z around its hub, and what stands still behind it
things.glb   furniture: tables, lamps, chairs, slot machines, the cage, bullion and coins
Coins that have drifted are in tools/inferno/b13_drifts.py.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from parts import *

WALNUT, DARK, BRASS, GILT, MARBLE, GREEN, STEEL, BRONZE = "inferno_walnut", "inferno_walnut_dark", "inferno_b13_brass", "inferno_b13_gilt", "marble_black", "marble_green", "inferno_steel", "vault_bronze"
OUT = "art/models/inferno_b13/"
HIGH = 4.7
FACE = .095 # From the middle of a wall to where the paneling starts, inside it.
box, lathe, tube, cut_out = kit.box, kit.lathe, kit.tube, kit.cut_out


def fan(r0, r1, count, thick, finish, spread=180, start=0, center=(0, 0), z=0.0, gap=.35):
    """Rays that widen outward, in the x, y plane."""
    made = []
    for i in range(count):
        a = math.radians(start + spread * (i + .5) / count)
        half = math.radians(spread / count / 2 * (1 - gap))
        p = [(center[0] + r * math.cos(b), center[1] + r * math.sin(b)) for r, b in ((r0, a - half), (r1, a - half), (r1, a + half), (r0, a + half))]
        made.append((p, thick))
    dots, faces = [], []
    for p, t in made:
        n = len(dots)
        dots += [(x, y, z) for x, y in p] + [(x, y, z + t) for x, y in p]
        faces += [[n + 4, n + 5, n + 6, n + 7], [n, n + 1, n + 5, n + 4], [n + 1, n + 2, n + 6, n + 5], [n + 2, n + 3, n + 7, n + 6], [n + 3, n, n + 4, n + 7]]
    return mesh(dots, faces, finish)


# --- The halls

def pilaster(half=0):
    """Half a meter wide, with its back at z 0. `half` -1 or 1 leaves only that side."""
    parts = [block(-.25, 0, 0, .25, .34, .17, MARBLE), block(-.23, .34, 0, .23, .37, .155, BRASS), block(-.22, .37, 0, .22, 3.72, .12, WALNUT),
             soup([(x - .022, .5, .11, x + .022, 3.6, .15, .008) for x in (-.165, -.099, -.033, .033, .099, .165)], WALNUT),
             soup([(-.24, 3.72, 0, .24, 3.76, .16), (-.26, 3.80, 0, .26, 3.88, .19), (-.28, 3.92, 0, .28, 4.03, .22)], BRASS),
             soup([(-.23, 3.76, 0, .23, 3.80, .14), (-.24, 3.88, 0, .24, 3.92, .16)], DARK), fan(.05, .30, 7, .02, GILT, center=(0, 3.40), z=.15)]
    if half:
        for part in parts:
            keep(part, (0, 0, 0), (half, 0, 0))
    return parts


CORNICE = [(0, 4.03), (.16, 4.03), (.16, 4.10), (.07, 4.10), (.07, 4.36), (.20, 4.36), (.20, 4.44), (.27, 4.44), (.27, 4.53), (.36, 4.53), (.36, HIGH - .004), (0, HIGH - .004)]


def bay(wide):
    """A stretch of wall between the middles of two pilasters."""
    w = wide / 2
    i = w - .25
    parts = [block(-i, 0, 0, i, .26, .07, MARBLE), block(-i, .26, 0, i, .285, .055, BRASS), block(-i, .285, 0, i, 1.18, .03, GREEN),
             soup([(-i, 1.18, 0, i, 1.25, .075), (-i, 1.25, 0, i, 1.275, .06)], BRASS), block(-i, 1.275, 0, i, 4.03, .02, WALNUT)]
    # Green marble within a double molding, and three stepped panels above.
    m = .16
    parts.append(soup([(-i + m, .42, .03, i - m, .445, .045), (-i + m, 1.03, .03, i - m, 1.055, .045), (-i + m, .42, .03, -i + m + .025, 1.055, .045), (i - m - .025, .42, .03, i - m, 1.055, .045)], BRASS))
    third = 2 * i / 3
    for k in (-1, 0, 1):
        x, a = k * third, third / 2 - .07
        top = 3.86 if k == 0 else 3.62
        parts.append(soup([(x - a, 1.42, .02, x + a, top, .05, .012), (x - a + .09, 1.52, .05, x + a - .09, top - .1, .075, .012)], WALNUT if k else DARK))
    parts.append(fan(.10, .5, 9, .012, BRASS, center=(0, 1.62), z=.076, gap=.55))
    parts.append(fan(.10, .40, 7, .012, BRASS, spread=180, start=180, center=(0, 3.66), z=.076, gap=.6))
    parts.append(soup([(-.012, 2.2, .076, .012, 3.2, .088), (-.06, 2.3, .076, -.05, 3.1, .086), (.05, 2.3, .076, .06, 3.1, .086)], BRASS))
    return parts


def frieze(wide):
    """The gilt flutes under the cornice, and the cornice."""
    count = round(wide / .16)
    step = wide / count
    return [beam(CORNICE, wide, WALNUT), soup([(-wide / 2 + step * k + .03, 4.13, .07, -wide / 2 + step * (k + 1) - .03, 4.33, .105, .02) for k in range(count)], GILT), soup([(-wide / 2, 4.105, .07, wide / 2, 4.12, .13), (-wide / 2, 4.445, .2, wide / 2, 4.46, .285)], BRASS)]


def run(a, b, count, at, yaw, ends=(1, 1)):
    """Paneling along a wall, from a to b on the wall's own line. `at(t)` gives the place."""
    wide = (b - a) / count
    parts = []
    first = bay(wide)
    for k in range(count):
        parts += copy(first, at(a + wide * (k + .5)), yaw)
    for thing in first:
        bpy.data.objects.remove(thing)
    whole = pilaster()
    for k in range(count + 1):
        if (k > 0 or ends[0]) and (k < count or ends[1]):
            parts += copy(whole, at(a + wide * k), yaw)
    for thing in whole:
        bpy.data.objects.remove(thing)
    parts += move(frieze(b - a), at((a + b) / 2), yaw)
    return parts


def coffers(x0, z0, x1, z1, nx, nz, skip=lambda x, z: False):
    """A ceiling of deep squares with gilt in the middle of each."""
    w, d = (x1 - x0) / nx, (z1 - z0) / nz
    top = HIGH - .003
    lines, lips, gold, rings = [], [], [], []
    for i in range(nx + 1):
        x = x0 + i * w
        lines.append((max(x - .2, x0), top - .36, z0, min(x + .2, x1), top, z1))
    for i in range(nx):
        for k in range(nz + 1):
            z = z0 + k * d
            lines.append((x0 + i * w + .2, top - .36, max(z - .2, z0), x0 + (i + 1) * w - .2, top, min(z + .2, z1)))
    for i in range(nx):
        for k in range(nz):
            a, b_, c, e = x0 + i * w + .2, z0 + k * d + .2, x0 + (i + 1) * w - .2, z0 + (k + 1) * d - .2
            for depth, out, where in ((.24, .10, lips), (.13, .22, lines), (.27, .035, gold)):
                where += [(a, top - depth, b_, c, top - depth + .11, b_ + out), (a, top - depth, e - out, c, top - depth + .11, e), (a, top - depth, b_ + out, a + out, top - depth + .11, e - out), (c - out, top - depth, b_ + out, c, top - depth + .11, e - out)]
            rings.append(((a + c) / 2, (b_ + e) / 2))
    parts = [soup(lines, WALNUT), soup(lips, DARK), soup(gold, GILT)]
    for x, z in rings:
        parts.append(move(fan(.16, .62, 12, .03, GILT, spread=360, gap=.3), (x, top - .012, z), turn=(90, 0, 0))[0])
        parts.append(lathe([(0, -.10), (.10, -.085), (.15, -.04), (.15, 0)], BRASS, (x, top, z), sides=12))
    return parts


def column():
    """At 0, 0. Fluted walnut on black marble, and a stepped head that takes the light from below."""
    top = HIGH - .36
    parts = [box((.86, .30, .86), (0, 0, 0), MARBLE, .02), box((.78, .05, .78), (0, .30, 0), BRASS, .01), box((.60, top - .35, .60), (0, .35, 0), WALNUT)]
    flutes = []
    for side in range(4):
        parts.append(move(soup([(x - .036, .55, .295, x + .036, top - .75, .335, .012) for x in (-.22, -.11, 0, .11, .22)], WALNUT), yaw=90 * side)[0])
        parts.append(move(fan(.06, .42, 9, .025, GILT, center=(0, top - .98), z=.335, gap=.3), yaw=90 * side)[0])
    for k, (w, h) in enumerate(((.70, .06), (.80, .10), (.92, .10), (1.06, .12))):
        y = top - .52 + (0, .10, .24, .38)[k]
        parts.append(box((w, h, w), (0, y, 0), BRASS if k % 2 == 0 else GILT, .008))
        parts.append(box((w - .12, .06, w - .12), (0, y + h - .01, 0), DARK))
    return parts


def halls():
    kit.start()
    nodes = {}
    f = FACE
    east = lambda t: (18 - f, 0, t)
    west = lambda t: (-18 + f, 0, t)
    south = lambda t: (t, 0, 29 - f)
    nodes["west"] = run(1.8, 29, 8, west, 90)
    nodes["east"] = run(18.8, 29, 3, east, -90) + run(1.8, 8.6, 2, east, -90)
    nodes["south"] = run(-18, 18, 10, south, 180)
    # Beside the elevator, whose doorway is 1.2 wide, and the sides of the core.
    front = lambda t: (t, 0, 1.3 + f)
    nodes["front"] = run(-8, -1.3, 2, front, 0) + run(1.3, 8, 2, front, 0) + move([beam(CORNICE, 2.6, WALNUT), block(-1.3, 2.75, 0, 1.3, 4.03, .03, DARK), fan(.25, .95, 11, .03, GILT, center=(0, 2.85), z=.03), soup([(-1.3, 2.68, 0, 1.3, 2.75, .10)], BRASS)], (0, 0, 1.3 + f))
    nodes["card_room"] = run(-5, 1.3, 2, lambda t: (8 + f, 0, t), 90, (1, 0)) + run(8, 18, 3, lambda t: (t, 0, -5 + f), 0) + run(-5, 1.8, 2, east, -90)
    nodes["ceiling_west"] = coffers(-18, 1.3, -7, 29, 3, 8)
    nodes["ceiling_east"] = coffers(7, 1.3, 18, 29, 3, 8)
    nodes["ceiling_north"] = coffers(-7, 1.3, 7, 8, 4, 2)
    nodes["ceiling_south"] = coffers(-7, 22, 7, 29, 4, 2)
    nodes["ceiling_card_room"] = coffers(8, -5, 18, 1.3, 3, 2)
    nodes["column"] = column()
    kit.export(OUT + "halls.glb", nodes, baked=True)


# --- The strongroom

DOOR = (-13.0, 2.0) # The middle of the opening, x and y.
OPENING = 1.98


def strongboxes(wide, high, w, h, seed, open_=0.03):
    """A wall of small steel doors, with its back at z 0 and its left lower corner at the origin. Some stand open."""
    dice = random.Random(seed)
    nx, ny = round(wide / w), round(high / h)
    w, h = wide / nx, high / ny
    doors, plates, knobs, holes, leaves, rims = [], [], [], [], [], []
    for i in range(nx):
        for k in range(ny):
            x, y = i * w, k * h
            if dice.random() < open_:
                holes.append((x + .012, y + .012, .015, x + w - .012, y + h - .012, .02))
                turn = dice.uniform(60, 150)
                leaf = soup([(.0, .012, 0, w - .03, h - .012, .018, .004)], STEEL)
                leaves.append(move(leaf, (x + .012, 0, .06), -turn)[0])
                leaves[-1].matrix_world = Matrix.Translation((0, 0, y)) @ leaves[-1].matrix_world
                continue
            doors.append((x + .006, y + .006, .02, x + w - .006, y + h - .006, .062, .008))
            plates.append((x + w * .5 - .03, y + h * .62, .06, x + w * .5 + .03, y + h * .62 + .022, .066, .002))
            knobs.append((x + w * .27 - .009, y + h * .33 - .009, .06, x + w * .27 + .009, y + h * .33 + .009, .074, .003))
            knobs.append((x + w * .73 - .009, y + h * .33 - .009, .06, x + w * .73 + .009, y + h * .33 + .009, .074, .003))
    bpy.context.view_layer.update()
    return [soup(doors, STEEL), soup(plates + knobs, BRASS), soup([(0, 0, 0, wide, high, .016)], "metal_dark"), *leaves]


def vault():
    kit.start()
    cx, cy = DOOR
    nodes = {}
    # The front: a steel wall with a round way through it, in stepped rings.
    z0, z1 = 1.05, 1.62
    circle = [(cx + OPENING * math.cos(math.tau * i / 64), cy + OPENING * math.sin(math.tau * i / 64)) for i in range(64)]
    floor_ = [(x, max(y, .02)) for x, y in circle]
    plate = cut_out([(-18, 0), (-8, 0), (-8, HIGH - .004), (-18, HIGH - .004)], z1 - z0, STEEL, (0, 0, (z0 + z1) / 2), holes=[floor_])
    front = [plate]
    ring = lambda outline, finish, sides=72: move(lathe(outline, finish, sides=sides), (cx, cy, z1), turn=(90, 0, 0))[0]
    r = OPENING
    for outline, finish in (([(r - .01, -.57), (r + .02, 0), (r + .02, .10), (r + .17, .10), (r + .17, 0)], STEEL), ([(r + .17, 0), (r + .17, .06), (r + .30, .06), (r + .30, 0)], BRONZE), ([(r + .30, 0), (r + .30, .03), (r + .42, .03), (r + .42, 0)], STEEL)):
        front.append(keep(ring(outline, finish), (0, .012, 0), (0, 1, 0)))
    heads = []
    for i in range(40):
        a = math.tau * (i + .5) / 40
        x, y = cx + (r + .235) * math.cos(a), cy + (r + .235) * math.sin(a)
        if y > .1:
            heads.append(move(lathe([(.034, 0), (.034, .012), (.024, .022), (0, .026)], STEEL, sides=8), (x, y, z1 + .06), turn=(90, 0, 0))[0])
    front += heads
    # Riveted plates beside it, a frieze over it and black marble at its foot.
    seams, rivets = [], []
    for x in (-17.72, -8.28):
        seams.append((x - .22, .32, z1, x + .22, 4.03, z1 + .035, .006))
        rivets += [(x + dx - .017, .5 + .25 * k - .017, z1 + .035, x + dx + .017, .5 + .25 * k + .017, z1 + .052, .008) for k in range(14) for dx in (-.15, .15)]
    front += [soup(seams, BRONZE), soup(rivets, STEEL), soup([(-18, 0, z1, cx - 1.1, .30, z1 + .07), (cx + 1.1, 0, z1, -8, .30, z1 + .07)], MARBLE)]
    front += move(frieze(10), (-13, 0, z1))
    for side in (-1, 1):
        x = cx + side * 3.55
        front += [soup([(x - .55, 1.1, z1, x + .55, 3.6, z1 + .03, .01), (x - .45, 1.2, z1 + .03, x + .45, 3.5, z1 + .05, .01)], STEEL), move(fan(.12, .42, 9, .015, BRASS, center=(x, 1.35), z=z1 + .05), (0, 0, 0))[0], soup([(x - .012, 2.0, z1 + .05, x + .012, 3.3, z1 + .065)], BRASS)]
    # A bridge of bronze plate over the lower edge of the ring.
    front.append(beam([(-.50, 0), (.72, 0), (.42, .15), (-.26, .15)], 1.7, BRONZE, (cx, 0, 1.33)))
    front.append(soup([(cx - .8, .15, 1.12 + .09 * k, cx + .8, .158, 1.135 + .09 * k) for k in range(7)], BRASS))
    nodes["front"] = front

    # The door, built facing +z with its inner side, then swung open to the hall. It hangs from the west.
    R = 1.90
    turned = lambda outline, finish, sides=72: move(lathe(outline, finish, sides=sides), turn=(90, 0, 0))[0]
    door = [turned([(0, -.62), (R + .14, -.62), (R + .14, -.50), (R + .02, -.50), (R + .02, -.34), (R - .06, -.34), (R - .06, -.16), (R - .14, -.16), (R - .14, 0), (R - .22, .02), (R - .22, -.03), (.0, -.03)], STEEL),
            turned([(R - .23, -.02), (R - .23, .045), (R - .34, .045), (R - .34, -.02)], BRONZE), turned([(.62, -.02), (.62, .10), (.50, .14), (.46, .14), (.46, .09), (0, .09)], BRONZE, 48), turned([(.20, .09), (.20, .19), (.12, .23), (0, .23)], STEEL, 24)]
    for i in range(24):
        a = math.tau * (i + .5) / 24
        c, s = math.cos(a), math.sin(a)
        door.append(move(lathe([(0, -.26), (.05, -.26), (.05, .10), (.042, .12), (0, .12)], STEEL, sides=10), (c * (R - .02), s * (R - .02), -.25), turn=(0, 0, math.degrees(a) - 90))[0])
        door.append(tube([(c * .60, s * .60, .045), (c * 1.50, s * 1.50, .045)], .024, STEEL, sides=8))
        door.append(move(soup([(-.05, -.06, -.02, .05, .06, .085, .012)], BRONZE), (c * 1.42, s * 1.42, 0), turn=(0, 0, math.degrees(a)))[0])
    for i in range(6): # Toothed quadrants join the rods to the middle.
        a = math.tau * i / 6
        door.append(move(cut_out([(-.16, .0), (.16, .0), (.24, .26), (.12, .33), (-.12, .33), (-.24, .26)], .05, BRONZE, r=.006), (math.cos(a) * .62, math.sin(a) * .62, .10), turn=(0, 0, math.degrees(a) - 90))[0])
    for x in (-.5, .5): # The time locks, behind glass.
        door += [block(x - .28, .86, -.03, x + .28, 1.22, .13, BRASS, .015), block(x - .23, .90, .125, x + .23, 1.18, .135, "#0a0a0a r0.12 m0")]
        for k in (-.115, .115):
            door.append(move(lathe([(.085, 0), (.085, .012), (.075, .014), (0, .014)], "#cfc4a6 r0.5 m0", sides=20), (x + k, 1.04, .134), turn=(90, 0, 0))[0])
            door.append(soup([(x + k - .004, 1.04, .148, x + k + .004, 1.10, .152), (x + k - .004, 1.036, .148, x + k + .045, 1.044, .152)], "#15110d r0.5 m0"))
    # Its outer face, with the wheel and the dial.
    back = [move(lathe([(R - .1, 0), (R - .1, .03), (R - .3, .05), (R - .32, .02), (1.0, .02), (.98, .05), (.86, .05), (.84, .02), (0, .02)], STEEL, sides=64), (0, 0, -.62), turn=(-90, 0, 0))[0]]
    hub = (.0, -.0, -.62)
    back.append(move(lathe([(.16, 0), (.16, .10), (.09, .16), (.09, .30), (0, .32)], BRONZE, sides=24), hub, turn=(-90, 0, 0))[0])
    for i in range(6):
        a = math.tau * i / 6
        back.append(tube([(0, 0, -.88), (math.cos(a) * .52, math.sin(a) * .52, -.88)], .022, BRASS))
    back.append(move(kit.modify(lathe([(.45, -.02), (.49, -.02), (.49, .02), (.45, .02), (.45, -.02)], BRASS, sides=40), "BEVEL", width=.008, segments=2), (0, 0, -.88), turn=(90, 0, 0))[0])
    door += back
    hinge = [block(-.16, -.5 + 1.0 * k, -.16, .16, -.5 + 1.0 * k + .5, .16, BRONZE, .03) for k in (-1, 0, 1, 2)]
    hinge = [thing for k, thing in enumerate(hinge) if k in (0, 1, 2)]
    swing = 104
    hx, hz = cx - R - .32, z1 + .16
    arm = [cut_out([(-R - .30, -.36), (-.72, -.16), (-.72, .16), (-R - .30, .36)], .16, BRONZE, (0, 0, -.72), r=.015)]
    leaf = door + arm
    # Shut, the inner face looks north into the room. The hinge is at x -R-.32 of the leaf then.
    for thing in leaf:
        thing.matrix_world = kit.turned(0, 180, 0) @ thing.matrix_world
    # After that half turn the hinge side is at +x of the leaf, so it is mirrored back by placing it from there.
    move(leaf, (-(R + .32) * -1, 0, 0)) if False else None
    bpy.context.view_layer.update()
    for thing in leaf: # The arm must reach to the west.
        pass
    move(leaf, (R + .32, 0, -.10))
    move(leaf, yaw=-swing)
    move(leaf, (hx, cy, hz))
    move(hinge, (hx, cy, hz))
    nodes["door"] = leaf + hinge + [tube([(hx, .3, hz), (hx, cy + 1.9, hz)], .055, STEEL, sides=14)]

    # Boxes line the room.
    wide = 1.30
    room_ = []
    back_ = strongboxes(9.4, 3.36, .40, .21, 5)
    room_ += move(back_, (-17.7, .3, -4.94))
    room_ += move(strongboxes(5.6, 3.36, .40, .21, 6), (-17.94, .3, .85), 90)
    room_ += move(strongboxes(5.6, 3.36, .40, .21, 7), (-8.06, .3, -4.75), -90)
    room_ += [soup([(-18, 0, -5, -8, .3, -4.85), (-18, 0, -5, -17.85, .3, 1.05), (-8.15, 0, -5, -8, .3, 1.05)], MARBLE), soup([(-18, 3.66, -5, -8, 3.80, -4.8), (-18, 3.66, -5, -17.8, 3.80, 1.05), (-8.2, 3.66, -5, -8, 3.80, 1.05)], BRASS)]
    room_.append(soup([(-18, 3.80, -5, -8, HIGH, -4.95), (-18, 3.80, -5, -17.95, HIGH, 1.05), (-8.05, 3.80, -5, -8, HIGH, 1.05)], STEEL))
    ribs = []
    for k in range(4):
        x = -16.75 + 2.5 * k
        ribs += [(x - .12, HIGH - .22, -5, x + .12, HIGH - .004, 1.05), (x - .2, HIGH - .06, -5, x + .2, HIGH - .004, 1.05)]
    room_.append(soup(ribs, STEEL))
    nodes["room"] = room_
    kit.export(OUT + "vault.glb", nodes, baked=True)


# --- The wheel. It turns around its hub, which is the origin, and faces +z.

def wheel():
    kit.start()
    wood, brass, face = "inferno_b13_wheel_wood", "inferno_b13_wheel_brass", "inferno_b13_wheel_face"
    flat = lambda outline, finish, sides=96: move(lathe(outline, finish, sides=sides, crease=30), turn=(90, 0, 0))[0]
    parts = [flat([(3.62, -.25), (3.96, -.25), (4.0, -.20), (4.0, .20), (3.96, .25), (3.72, .25), (3.66, .20), (3.62, .10)], wood), flat([(3.985, -.12), (4.02, -.12), (4.02, .12), (3.985, .12)], brass),
             flat([(3.70, .24), (3.70, .275), (3.755, .275), (3.755, .24)], brass), flat([(3.90, .24), (3.90, .275), (3.935, .275), (3.935, .24)], brass),
             flat([(2.46, -.16), (2.62, -.18), (2.72, -.18), (2.72, .13), (2.66, .20), (2.52, .20), (2.46, .12)], wood), flat([(2.69, .12), (2.69, .16), (2.74, .16), (2.74, .10)], brass)]
    # The numbers, 48 of them, a little dished.
    dots, uvs, faces = [], [], []
    for i in range(49):
        for ring, (r, z) in enumerate(((3.70, .11), (2.70, .05))):
            pass
    for i in range(48):
        for k in range(2):
            a0, a1 = math.tau * (i + k / 2) / 48, math.tau * (i + (k + 1) / 2) / 48
            n = len(dots)
            u0, u1 = ((i % 8) + k / 2) / 8, ((i % 8) + (k + 1) / 2) / 8
            # Seen from the front the numbers run clockwise, with their heads to the rim.
            for a, u in ((a0, u0), (a1, u1)):
                for r, z, v in ((3.70, .11, 0.0), (2.70, .05, 1.0)):
                    dots.append((math.sin(a) * r, math.cos(a) * r, z))
                    uvs.append((u, v))
            faces.append([n, n + 1, n + 3, n + 2])
    parts.append(mesh(dots, faces, face, uvs))
    parts.append(flat([(2.70, -.12), (3.70, -.12)], wood))
    for i in range(48): # A brass pin between each two, with a round head.
        a = math.tau * i / 48
        x, y = math.sin(a) * 3.83, math.cos(a) * 3.83
        parts.append(move(lathe([(.026, 0), (.026, .20), (.044, .22), (.05, .25), (.036, .285), (0, .295)], brass, sides=8), (x, y, .24), turn=(90, 0, 0))[0])
    for i in range(16): # Turned spokes.
        a = 360 * (i + .5) / 16
        long_ = lathe([(.07, .62), (.10, .72), (.10, .80), (.055, .86), (.07, 1.0), (.115, 1.35), (.085, 1.75), (.05, 1.95), (.085, 2.02), (.085, 2.10), (.05, 2.16), (.075, 2.30), (.075, 2.50)], wood, sides=10)
        parts.append(move(long_, turn=(0, 0, a))[0])
        parts.append(move(lathe([(.09, 1.985), (.105, 2.06), (.09, 2.135)], brass, sides=10), turn=(0, 0, a))[0])
    parts += [flat([(.86, -.3), (.86, .16), (.80, .24), (.66, .26), (.62, .24)], wood, 48), flat([(.84, .16), (.90, .18), (.90, .22), (.83, .25)], brass, 48), flat([(.64, .22), (.64, .30), (.50, .40), (.30, .46), (.26, .52), (.16, .58), (0, .60)], brass, 48), fan(.68, .80, 24, .03, brass, 360, z=.245, gap=.5)]
    fan_ = []
    for i in range(16): # A star of two slopes on the boss.
        a, half = math.tau * i / 16, math.tau / 40
        dots = [(math.cos(a) * .60, math.sin(a) * .60, .325), (math.cos(a + half) * .30, math.sin(a + half) * .30, .47), (math.cos(a) * .28, math.sin(a) * .28, .53), (math.cos(a - half) * .30, math.sin(a - half) * .30, .47)]
        fan_.append(mesh(dots, [[0, 1, 2], [0, 2, 3]], brass))
    parts += fan_
    # What stands still: a gilt sunrise on the wall behind, the frame around it, and the leather tongue. Its wall is at z -1.
    still = []
    cy = .5
    low, high, side = -cy, HIGH - cy, 5.1
    rays = 40
    dots, faces, dark, darks = [], [], [], []
    edge = lambda a: min(side / max(abs(math.cos(a)), 1e-6), (high if math.sin(a) > 0 else -low) / max(abs(math.sin(a)), 1e-6))
    start = -math.asin(cy / 5.2)
    for i in range(rays):
        a0 = start + (math.pi - 2 * start) * i / rays
        a1 = start + (math.pi - 2 * start) * (i + 1) / rays
        am = (a0 + a1) / 2
        into, faces_ = (dots, faces)
        n = len(into)
        for a, z in ((a0, -.985), (am, -.90), (a1, -.985)):
            for r in (1.0, edge(a)):
                into.append((math.cos(a) * r, math.sin(a) * r, z))
        faces_ += [[n, n + 1, n + 3, n + 2], [n + 2, n + 3, n + 5, n + 4]]
    still.append(mesh(dots, faces, GILT))
    for sx in (-1, 1): # Stepped sides.
        for k, (out, wide, deep, what) in enumerate(((5.1, .34, .85, WALNUT), (4.90, .20, .62, BRASS), (4.70, .20, .42, WALNUT))):
            x0, x1 = sorted((sx * (out - wide), sx * out))
            still.append(block(x0, low, -1, x1, high - .004, -1 + deep, what, .01))
        still.append(soup([(sx * 4.93 - .05 * 0 - .09 + .06 * k - .012, low + .3, -.15, sx * 4.93 - .09 + .06 * k + .012, high - .9, -.135) for k in range(4)], BRASS))
    still.append(soup([(-5.1, high - .22, -1, 5.1, high - .004, -.62)], WALNUT))
    still += [tube([(0, 0, -1), (0, 0, -.2)], .17, BRASS, sides=20), box((.5, .8, .14), (0, -.5, -.98), BRONZE, .02)]
    # The tongue hangs from a bracket under the ceiling and clicks from pin to pin.
    still += [box((.34, .09, .75), (0, high - .10, -.35 + .55), BRONZE, .01), box((.16, .16, .10), (0, high - .24, .47), BRASS, .01), move(cut_out([(-.05, 0), (.05, 0), (.028, -.30), (0, -.34), (-.028, -.30)], .018, "#4a2a16 r0.6 m0", r=.003), (0, high - .16, .46), turn=(0, 0, 7))[0]]
    kit.export(OUT + "wheel.glb", {"wheel": parts, "still": still}, baked=False)


# --- Furniture

def things():
    kit.start()
    nodes = {}
    green, white, felt = "#0e3a28 r0.3 m0", "#efe6cf r0.5 m0 g1.2", "casino_felt_green"
    # A roulette table, 2.9 x 1.35, its wheel at the +x end.
    parts = [cut_out(kit.rounded(2.9, 1.35, .28), .06, WALNUT, (0, .80, 0), (90, 0, 0), r=.012), cut_out(kit.rounded(2.66, 1.12, .2), .02, felt, (0, .828, 0), (90, 0, 0)), cut_out(kit.rounded(2.6, 1.05, .2), .14, DARK, (0, .70, 0), (90, 0, 0), r=.01)]
    outer, inner = kit.rounded(2.92, 1.37, .29), kit.rounded(2.68, 1.13, .19)
    parts.append(cut_out(outer, .07, DARK, (0, .853, 0), (90, 0, 0), r=.022, holes=[inner]))
    sheet_ = mesh([(-1.29, .8405, -.52), (1.05, .8405, -.52), (1.05, .8405, .5), (-1.29, .8405, .5)], [[0, 3, 2, 1]], "inferno_b13_cloth", [(0, 0), (1, 0), (1, 1), (0, 1)])
    parts.append(sheet_)
    parts += [lathe([(.40, 0), (.42, .05), (.40, .09), (.37, .10), (.34, .085), (.31, .05)], WALNUT, (.93, .835, 0), sides=40), lathe([(.33, .066), (.30, .045), (.22, .035), (.20, .045), (.10, .055), (.05, .10), (.03, .17), (.045, .19), (0, .21)], BRASS, (.93, .835, 0), sides=36)]
    for i in range(37):
        a = math.tau * i / 37
        parts.append(move(soup([(.225, -.0, -.018, .30, .012, .018)], ("#7a1512 r0.4 m0", "#0c0b0a r0.4 m0")[i % 2] if i else "#0f4a30 r0.4 m0"), (.93, .872, 0), math.degrees(a))[0])
    for x in (-.95, .95): # Stepped pedestals.
        parts += [box((.42, .55, .62), (x, .10, 0), WALNUT, .02), box((.62, .10, .86), (x, 0, 0), DARK, .02), box((.52, .06, .74), (x, .60, 0), DARK, .015)]
        parts += [soup([(x - .16 + .08 * k - .018, .16, .31, x - .16 + .08 * k + .018, .58, .33, .006) for k in range(5)], BRASS), move(soup([(-.16 + .08 * k - .018, .16, .31, -.16 + .08 * k + .018, .58, .33, .006) for k in range(5)], BRASS), (x, 0, 0), 180)[0]]
    parts.append(box((1.5, .14, .12), (0, .22, 0), WALNUT, .02))
    nodes["roulette"] = parts
    # A round table for cards.
    parts = [lathe([(0, .74), (.60, .74), (.66, .735), (.70, .75), (.70, .785), (.66, .80), (.61, .795), (.60, .79), (0, .79)], DARK, sides=48), lathe([(0, .7925), (.605, .7925)], felt, sides=48), lathe([(.34, 0), (.34, .05), (.30, .07), (.13, .12), (.09, .20), (.09, .52), (.15, .60), (.30, .70), (.40, .74)], WALNUT, sides=24), lathe([(.345, .05), (.35, .065), (.30, .075)], BRASS, sides=24)]
    nodes["cards"] = parts
    # Lamps hang from the ceiling, whose beams and fields are not equally high: the rod goes on up into it.
    shade = lambda x, y: [lathe([(.33, 0), (.335, .012), (.30, .05), (.16, .145), (.085, .20), (.07, .235)], green, (x, y, 0), sides=32), lathe([(.07, .225), (.082, .19), (.155, .135), (.295, .045), (.325, .004)][::1], white, (x, y, 0), sides=32), lathe([(.085, .20), (.085, .245), (.05, .275), (.03, .30), (0, .30)], BRASS, (x, y, 0), sides=20), lathe([(.332, -.006), (.343, .004), (.332, .016)], BRASS, (x, y, 0), sides=32), kit.modify(lathe([(0, .05), (.035, .06), (.05, .095), (.04, .13), (.02, .16), (0, .16)], "#ffe2ad r0.4 m0 g5", (x, y, 0), sides=14), "TRIANGULATE")]
    parts = []
    for x in (-.8, 0, .8):
        parts += shade(x, 0)
    parts += [tube([(-.8, .30, 0), (-.8, .44, 0), (.8, .44, 0), (.8, .30, 0)], .014, BRASS), tube([(0, .30, 0), (0, .44, 0)], .014, BRASS)]
    for x in (-.55, .55):
        parts.append(tube([(x, .44, 0), (x, 2.6, 0)], .011, BRASS))
        parts.append(lathe([(0, .40), (.03, .42), (.03, .46), (0, .48)], BRASS, (x, 0, 0), sides=12))
    nodes["lamp_long"] = parts
    nodes["lamp"] = shade(0, 0) + [tube([(0, .30, 0), (0, 2.6, 0)], .012, BRASS)]
    # A slot machine on its iron stand. The front is +z.
    cast, oak = "#a58a58 r0.35 m0.6", DARK
    parts = [soup([(-.21, .06, -.18, .21, .80, .18)], oak), box((.50, .06, .44), (0, 0, 0), MARBLE, .01), box((.48, .04, .42), (0, .80, 0), BRASS, .008), soup([(-.15 + .06 * k - .012, .14, .18, -.15 + .06 * k + .012, .72, .195) for k in range(6)], BRASS)]
    outline = [(-.20, 0), (.20, 0), (.20, .46), (.17, .56), (.11, .63), (.0, .665), (-.11, .63), (-.17, .56), (-.20, .46)]
    window = [(-.135, .335), (.135, .335), (.135, .425), (-.135, .425)]
    parts += [cut_out([(x * .98, y) for x, y in outline], .34, oak, (0, .84, -.01), r=.008), cut_out(outline, .05, cast, (0, .84, .185), r=.012, holes=[window])]
    parts += [move(fan(.05, .15, 11, .014, "#d8b25e r0.3 m0.6", center=(0, 0), gap=.3), (0, 1.30, .21))[0], soup([(-.15, 1.165, .205, .15, 1.175, .225), (-.15, 1.265, .205, .15, 1.275, .225), (-.15, 1.165, .205, -.14, 1.275, .225), (.14, 1.165, .205, .15, 1.275, .225)], BRASS)]
    parts += [soup([(-.12, .985, .205, .12, 1.09, .216, .006), (-.16, .87, .205, .16, .96, .222, .01)], "#5c1614 r0.35 m0"), soup([(-.10, 1.0, .214, .10, 1.075, .22, .004)], "#15110d r0.2 m0")]
    parts += [lathe([(0, .0), (.10, .0), (.135, .03), (.14, .05), (.125, .05), (.10, .02), (0, .015)], cast, (0, .845, .27), sides=24), box((.10, .03, .05), (.09, 1.475, .15), BRASS, .008), lathe([(.02, 0), (.02, .02), (0, .02)], BRASS, (.09, 1.50, .15), sides=12)]
    parts += [move(lathe([(.055, 0), (.055, .03), (.03, .05), (0, .05)], cast, sides=18), (.20, 1.16, .06), turn=(0, 0, -90))[0]]
    nodes["slot"] = parts
    nodes["slot_lever"] = [tube([(.0, 0, 0), (.035, .0, 0), (.05, .06, .0), (.05, .36, .0)], .011, "#b9b4a8 r0.3 m0.7", smooth=3), lathe([(0, -.03), (.022, -.022), (.03, 0), (.022, .022), (0, .03)], "#15110d r0.2 m0", (.05, .385, 0), sides=16)]
    # A reel, 9 cm in radius, around x.
    dots, uvs, faces = [], [], []
    for i in range(31):
        a = math.tau * i / 30
        for x, u in ((-.04, 0), (.04, 1)):
            dots.append((x, math.sin(a) * .10, math.cos(a) * .10))
            uvs.append((u, i / 30))
    faces = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(30)]
    nodes["slot_reel"] = [mesh(dots, faces, "inferno_b13_reels", uvs, smooth=True)]
    # The cage: 2.4 m of counter and bars. The public stands at +z.
    w = 1.2
    parts = [soup([(-w, 0, -.35, w, .12, .30)], MARBLE), block(-w, .12, -.30, w, 1.02, .24, WALNUT), block(-w, 1.02, -.42, w, 1.09, .40, MARBLE, .012), soup([(-w, .97, .24, w, 1.02, .30), (-w, .12, .24, w, .16, .27)], BRASS)]
    for x in (-.8, 0, .8):
        parts.append(soup([(x - .33, .24, .24, x + .33, .90, .265, .008), (x - .25, .32, .265, x + .25, .82, .285, .008)], GREEN if x == 0 else WALNUT))
    for x in (-w, w):
        half = block(x - .09, 1.09, -.10, x + .09, 2.97, .10, BRONZE, .01)
        parts.append(keep(half, (x, 0, 0), (-1 if x > 0 else 1, 0, 0)))
    bars = []
    top = 2.92
    for k in range(1, 20):
        x = -w + 2 * w * k / 20
        inside = abs(x) < .40
        y = 1.09 if not inside else 1.58 + .24 * math.sqrt(max(0, 1 - (x / .42) ** 2))
        bars.append(tube([(x, y, 0), (x, top, 0)], .0105, BRASS, sides=8))
        bars.append(lathe([(0, 2.32), (.024, 2.345), (0, 2.37)], BRASS, (x, 0, 0), sides=8))
    parts += bars
    arch = [(math.cos(math.pi * i / 14) * .42, 1.57 + math.sin(math.pi * i / 14) * .25, 0) for i in range(15)]
    parts += [tube([(.42, 1.09, 0)] + arch + [(-.42, 1.09, 0)], .022, BRASS), soup([(-w, 2.10, -.02, w, 2.13, .02), (-w, 2.62, -.02, w, 2.65, .02), (-w, 1.09, -.03, -.42, 1.12, .03), (.42, 1.09, -.03, w, 1.12, .03)], BRASS), fan(.06, .24, 7, .012, BRASS, center=(0, 2.68), z=-.006)]
    parts += [beam([(-.16, 2.9), (.16, 2.9), (.16, 2.98), (.10, 2.98), (.10, 3.22), (.20, 3.22), (.20, 3.34), (-.20, 3.34), (-.20, 3.22), (-.10, 3.22), (-.10, 2.98), (-.16, 2.98)], 2 * w, WALNUT), soup([(-w + .12 * k + .025, 3.0, .10, -w + .12 * (k + 1) - .025, 3.20, .122, .01) for k in range(20)], GILT)]
    parts += [box((.62, .02, .34), (0, 1.09, .12), BRASS, .006), soup([(-.35, 1.12, .0, .35, 1.16, .02)], BRASS)]
    nodes["cage"] = parts
    # A chair for the tables: walnut, with a round back and green leather.
    for chair, leather in (("chair", "#1c3a2c r0.45 m0"), ("chair_red", "#4a130c r0.45 m0")): # The red ones stand on B15.
        seat = [box((.48, .07, .46), (0, .42, 0), leather, .03, steps=3), box((.50, .06, .48), (0, .37, 0), WALNUT, .012)]
        for x in (-.21, .21):
            seat.append(cut_out([(-.028, 0), (.018, 0), (.028, .38), (-.028, .38)], .045, WALNUT, (x, 0, .20), r=.006))
            seat.append(tube([(x, 0, -.27), (x, .40, -.21), (x * .98, .72, -.25), (x * .92, .92, -.31)], .021, WALNUT, smooth=4))
        n = 9
        curve = [(-.22 + .44 * k / (n - 1), -.05 * math.sin(math.pi * k / (n - 1))) for k in range(n)]
        for y0, y1, finish, deep in ((.86, .98, WALNUT, .016), (.52, .83, leather, .024)):
            dots, faces = [], []
            for x, z in curve:
                for y in (y0, y1):
                    lean = -.235 - (y - .5) * .16
                    dots += [(x, y + (.03 * math.sin(math.pi * (x / .44 + .5)) if y == y1 and finish == WALNUT else 0), z + lean + deep), (x, y + (.03 * math.sin(math.pi * (x / .44 + .5)) if y == y1 and finish == WALNUT else 0), z + lean - deep)]
            for k in range(n - 1):
                a, c = 4 * k, 4 * k + 4
                faces += [[a, c, c + 2, a + 2], [c + 1, a + 1, a + 3, c + 3], [a + 2, c + 2, c + 3, a + 3], [a + 1, c + 1, c, a]]
            faces += [[0, 2, 3, 1], [4 * n - 4, 4 * n - 3, 4 * n - 1, 4 * n - 2]]
            back = mesh(dots, faces, finish, smooth=True)
            kit.tidy(back)
            seat.append(kit.bevel(back, .008, 2))
        nodes[chair] = seat
    # Bullion on a low barrow, stacked crosswise.
    dice = random.Random(3)
    bars = []
    gold = "#8c6224 r0.35 m0.6"
    dots, faces = [], []

    def bar(x, y, z, yaw):
        n = len(dots)
        c, s = math.cos(yaw), math.sin(yaw)
        for lx, ly, lz in ((-.125, 0, -.04), (.125, 0, -.04), (.125, 0, .04), (-.125, 0, .04), (-.112, .045, -.028), (.112, .045, -.028), (.112, .045, .028), (-.112, .045, .028)):
            dots.append((x + lx * c + lz * s, y + ly, z - lx * s + lz * c))
        faces.extend([[n + i for i in f] for f in ((7, 6, 5, 4), (0, 1, 2, 3), (3, 2, 6, 7), (2, 1, 5, 6), (1, 0, 4, 5), (0, 3, 7, 4))])
    for layer in range(9):
        for i in range(3 if layer % 2 else 9):
            for k in range(3 if layer % 2 == 0 else 9):
                if layer > 6 and dice.random() < .45:
                    continue
                j = dice.uniform(-.004, .004)
                if layer % 2 == 0:
                    bar((k - 1) * .262 + j, .16 + layer * .046, (i - 4) * .0875 + j, dice.uniform(-.02, .02))
                else:
                    bar((k - 4) * .0875 + j, .16 + layer * .046, (i - 1) * .262 + j, math.pi / 2 + dice.uniform(-.02, .02))
    stack = mesh(dots, faces, gold)
    nodes["bullion"] = [stack, box((.92, .04, .92), (0, .12, 0), WALNUT, .006), soup([(-.42, 0, -.40, -.34, .12, .40), (.34, 0, -.40, .42, .12, .40), (-.04, 0, -.40, .04, .12, .40)], WALNUT)]
    # Coins: one to look at closely, one for far away. The big ones are easier to see.
    coin = "inferno_b13_coin"
    r = .0175
    near = lathe([(0, .0010), (r * .80, .0010), (r * .84, .0016), (r * .96, .0016), (r, .0011), (r, -.0011), (r * .96, -.0016), (r * .84, -.0016), (r * .80, -.0010), (0, -.0010)][::-1], coin, sides=16)
    nodes["coin"] = [near]
    nodes["coin_far"] = [lathe([(0, -.0016), (r, -.0016), (r, .0016), (0, .0016)], coin, sides=7)]
    # Where coins still come down: a stepped bronze funnel in the middle of a coffer. Its top is the ceiling.
    nodes["chute"] = [lathe([(.13, -.42), (.15, -.42), (.15, -.34), (.22, -.30), (.22, -.22), (.34, -.16), (.34, -.08), (.48, -.05), (.48, 0)], BRONZE, sides=24), lathe([(0, -.36), (.13, -.36), (.13, -.42)], "#060504 r0.9 m0", sides=16)]
    # A stack of plaques and chips for the tables.
    parts = []
    for k, (x, z, n, tone) in enumerate(((0, 0, 14, "#7a1512"), (.045, .012, 9, "#cdbb93"), (.012, .046, 17, "#102a20"), (.058, .055, 6, "#8a6426"))):
        for i in range(n):
            j = dice.uniform(-.0015, .0015)
            parts.append(lathe([(0, 0), (.0195, 0), (.0195, .0034), (0, .0034)], tone + " r0.4 m0", (x + j, i * .0036, z - j), sides=12))
    nodes["chips"] = parts
    kit.export(OUT + "things.glb", nodes, baked=False)


asked = [a for a in sys.argv[1:] if not a.startswith("-")] or ["halls", "vault", "wheel", "things"]
for name in asked:
    {"halls": halls, "vault": vault, "wheel": wheel, "things": things}[name]()
