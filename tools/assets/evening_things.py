#!/usr/bin/env python3
"""Shapes what the hotel, the restaurant, the jazz club, the casino and the Merrow House share: gowns, table linen,
cups and pots, a siphon, cameras, barrels, a wooden cat, and small things of a house a hundred years ago.

    python3 tools/assets/evening_things.py            # writes art/models/evening_things/ and evening_gowns/
    python3 tools/assets/evening_things.py --look     # draws them to out/look/evening_*.jpg as well

`made(..., kit="evening_things")` and `stored(..., kit="evening_things")` put one among a prop's boxes, and
MadeModel.add puts one in a script. All stand on y = 0 and face +Z, except where a comment says otherwise.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from clay import *

LINEN, CHINA, BRASS = "#ece5d6 r0.75", "#ece8dc r0.2", "#b98f42 r0.35 m0.8"
STEEL, IRON, WOOD = "#b4b8b9 r0.2 m0.9", "#2a2a2c r0.5", "#5a3a22 r0.5"


def linear(hexed):
    return Vector(kit._linear("#" + hexed.lstrip("#")[:6]))


def web(rows, finish, around=True, caps=(False, False), angle=60):
    """A skin over rows of points, each as long as the others."""
    count = len(rows[0])
    dots = [tuple(game(*p)) for row in rows for p in row]
    faces = []
    for i in range(len(rows) - 1):
        for j in range(count if around else count - 1):
            a, b_ = i * count + j, i * count + (j + 1) % count
            faces.append((a, b_, b_ + count, a + count))
    if caps[0]:
        faces.append(tuple(range(count))[::-1])
    if caps[1]:
        faces.append(tuple(range((len(rows) - 1) * count, len(rows) * count)))
    data = bpy.data.meshes.new("web")
    data.from_pydata(dots, [], faces)
    return sharpen(kit._add("web", data, finish), angle)


def limb(path, radii, finish, sides=12, flat=1.0, folds=0.0, count=5, caps=(True, True)):
    """A bar along a path that swells and thins. `flat` thins it along z."""
    points = [Vector(p) for p in path]
    rows = []
    for i, p in enumerate(points):
        ahead = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = ahead.cross(Vector((0, 0, 1)) if abs(ahead.z) < .9 else Vector((1, 0, 0))).normalized()
        up = side.cross(ahead)
        r = radii[i] if isinstance(radii, (list, tuple)) else radii
        rows.append([p + (side * math.cos(a) + up * math.sin(a) * flat) * r * (1 + folds * math.sin(a * count + i * .5)) for a in (math.tau * k / sides for k in range(sides))])
    return web(rows, finish, caps=caps)


def eased(path, steps=4):
    """More points on a path, with its corners rounded."""
    pts = [Vector(p) for p in path]
    out = []
    for i in range(len(pts) - 1):
        a, b_, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(steps):
            t = k / steps
            out.append(.5 * ((2 * b_) + (c - a) * t + (2 * a - 5 * b_ + 4 * c - d) * t * t + (3 * b_ - a - 3 * c + d) * t ** 3))
    return [tuple(p) for p in out] + [tuple(pts[-1])]


def spline(keys, y):
    """Values between keys of (y, value, value...), from the highest to the lowest."""
    for a, b_ in zip(keys, keys[1:]):
        if y >= b_[0]:
            t = (a[0] - y) / max(1e-6, a[0] - b_[0])
            t = max(0, min(1, t))
            t = t * t * (3 - 2 * t) * .6 + t * .4
            return [p + (q - p) * t for p, q in zip(a[1:], b_[1:])]
    return list(keys[-1][1:])


def frock(keys, finish, rows=26, columns=54, folds=9, seed=0, hollow=True, sway=.35):
    """The skin of a dress. Keys are (height, half width, half depth, middle z, how deep its folds are)."""
    top, foot = keys[0][0], keys[-1][0]
    out = []
    for i in range(rows):
        y = top + (foot - top) * i / (rows - 1)
        rx, rz, cz, deep = spline(keys, y)
        ring = []
        for j in range(columns):
            a = math.tau * j / columns
            wave = math.sin(a * folds + seed + sway * math.sin(y * 3 + seed)) * .7 + math.sin(a * (folds * 1.7 // 1) + seed * 2 + y * 1.2) * .45
            k = 1 + deep * wave
            c, s = math.cos(a), math.sin(a)
            ring.append((rx * k * math.copysign(abs(s) ** .9, s), y + .012 * deep * 8 * math.sin(a * 2 + seed) * (i == rows - 1), cz + rz * k * math.copysign(abs(c) ** .9, c)))
        out.append(ring)
    if hollow: # The hem turns in, so that nobody looks through the back of the cloth.
        out.append([(x * .93, y + .03, cz_ * .93) for x, y, cz_ in out[-1]])
    return web(out, finish, caps=(True, hollow))


def ringed(keys, y, grow, thick, finish, turns=1):
    """A band round a dress at a height."""
    rx, rz, cz, _ = spline(keys, y)
    path = [((rx + grow) * math.sin(a), y, cz + (rz + grow) * math.cos(a)) for a in (math.tau * k / 28 for k in range(29))]
    return tube(path, thick, finish, sides=6)


# --- Gowns

def hanger(y, wide, wire="#b9bcbd r0.35 m0.9", bar="#7a5230 r0.5", drop=.045):
    """Its hook ends 0.075 above y."""
    hook = tube([(0, y - .01, 0), (0, y + .035, 0), (.013, y + .048, 0), (.013, y + .064, 0), (0, y + .074, 0), (-.012, y + .066, 0)], .0025, wire, sides=5, smooth=2)
    yoke = limb(eased([(-wide / 2, y - drop, 0), (-wide * .22, y - .014, 0), (0, y, 0), (wide * .22, y - .014, 0), (wide / 2, y - drop, 0)], 3), .009, bar, 7)
    return [hook, yoke]


def evening_gown(tone, cut, seed):
    """Hanging from y = 0, 1.45 long, its front at +Z."""
    out = hanger(-.05, .34)
    if cut == "bias": # Cut on the bias, with thin straps and a low back.
        keys = [(-.20, .125, .045, .012, .02), (-.26, .150, .062, .014, .02), (-.36, .125, .052, .008, .02), (-.46, .108, .046, 0, .03), (-.62, .145, .060, 0, .05), (-.85, .155, .066, 0, .09), (-1.15, .19, .085, 0, .15), (-1.46, .26, .12, 0, .20)]
        straps, wide = [(.085, -.20), (.10, -.068)], .005
    elif cut == "full": # A tight bodice and a wide skirt.
        keys = [(-.19, .135, .052, .014, .02), (-.27, .150, .066, .016, .02), (-.37, .122, .052, .006, .02), (-.44, .104, .046, 0, .02), (-.50, .15, .075, 0, .10), (-.80, .235, .125, 0, .13), (-1.15, .29, .15, 0, .15), (-1.42, .33, .165, 0, .16)]
        straps, wide = [(.10, -.19), (.12, -.080)], .014
    else: # A sheath with a train of pleats.
        keys = [(-.13, .150, .040, .006, .02), (-.22, .160, .062, .014, .02), (-.34, .130, .055, .008, .02), (-.45, .112, .048, 0, .02), (-.62, .150, .062, 0, .03), (-.95, .140, .060, 0, .05), (-1.18, .15, .07, 0, .13), (-1.48, .25, .12, 0, .22)]
        straps, wide = [(.11, -.13), (.12, -.080)], .020
    finish = f"#{tone} {'r0.75' if cut == 'sheath' else 'r0.35'}"
    dress = frock(keys, finish, folds={"bias": 7, "full": 13, "sheath": 11}[cut], seed=seed)
    # The neck dips in front.
    top = keys[0][0]
    bend(dress, lambda p: Vector((p.x, p.y + (max(0, 1 - (top - p.y) / .09) if p.y <= top + .001 else 0) * (.055 * min(1, abs(p.x) / .10) - .028 * (p.z > .02)), p.z)))
    out.append(dress)
    for side in (-1, 1):
        for z in (.040, -.028):
            out.append(limb(eased([(side * straps[0][0], straps[0][1] + .03, z), (side * (straps[0][0] + straps[1][0]) / 2, (straps[0][1] + straps[1][1]) / 2 + .01, z * .8), (side * straps[1][0], straps[1][1] + .004, z * .15)], 3), wide, finish, 6, .35))
    if cut == "bias":
        out.append(ringed(keys, -.455, .002, .005, finish))
    elif cut == "full":
        out += [ringed(keys, -.445, .003, .010, finish), limb(eased([(.05, -.445, .052), (.075, -.52, .085), (.08, -.68, .12), (.10, -.80, .135)], 3), [.012, .02, .024, .024, .024, .026, .026, .028, .03, .03], finish, 8, .4), limb(eased([(.04, -.44, .055), (.0, -.415, .07), (-.035, -.445, .058), (.0, -.47, .066), (.04, -.44, .055)], 3), .013, finish, 7, .6)]
    else:
        out += [lathe([(.022, 0), (.02, .006), (.008, .009), (0, .009)], "#cfd6da r0.2 m0.9", (.06, -.45, .046), (90, 0, 0), 12)]
    deep = linear(tone) * .5
    tint(dress, lambda at, c: c.lerp(deep, .35 * max(0, min(1, (-.5 - at.y)))))
    shade(out, .05, .75)
    return out


def mourning_gown(tone, trim, stand=True):
    """Of about 1890: a high neck, full upper sleeves, a fitted waist and a flounced skirt with a train.
    On its form the neck is at 1.5 and the hem at 0.03."""
    finish, edge = f"#{tone} r0.75", f"#{trim} r0.5"
    keys = [(1.505, .050, .050, .0, .0), (1.455, .058, .056, .0, .0), (1.42, .125, .070, -.004, .0), (1.37, .170, .088, .0, .0), (1.27, .165, .118, .016, .0), (1.15, .135, .104, .008, .0), (1.06, .118, .092, .0, .0), (1.0, .150, .118, -.006, .02), (.88, .195, .165, -.03, .035), (.6, .255, .235, -.05, .05), (.3, .32, .31, -.075, .06), (.035, .385, .40, -.10, .065)]
    body = frock(keys, finish, rows=40, columns=60, folds=12, seed=2)
    out = [body]
    for y, r in ((.05, .020), (.17, .014)): # Flounces at the hem
        rx, rz, cz, _ = spline(keys, y)
        rows = [[((rx * 1.02 + grow * (1 + .5 * math.sin(a * 34))) * math.sin(a), y + dy, cz + (rz * 1.02 + grow * (1 + .5 * math.sin(a * 34))) * math.cos(a)) for a in (math.tau * k / 102 for k in range(102))] for dy, grow in ((.075, .0), (.035, .018), (-.03, .030))]
        out.append(web(rows, finish))
        out.append(ringed(keys, y + .078, rx * .03, .006, edge))
    for side in (-1, 1): # Sleeves, full at the shoulder and narrow at the wrist
        path = eased([(side * .150, 1.375, -.004), (side * .205, 1.33, .0), (side * .235, 1.22, .010), (side * .225, 1.10, .045), (side * .185, 1.015, .105), (side * .135, .975, .150)], 3)
        out.append(limb(path, [.045, .066, .078, .084, .084, .078, .066, .055, .047, .043, .040, .037, .034, .031, .029, .028], finish, 14, 1, .05, 6))
        out.append(limb([path[-1], (path[-1][0] - side * .012, path[-1][1] - .008, path[-1][2] + .014)], [.032, .036], edge, 12))
    # A bustle behind, a sash, a collar and jet buttons
    out.append(limb(eased([(0, 1.05, -.095), (0, 1.0, -.16), (0, .88, -.225), (0, .70, -.262), (0, .5, -.27)], 3), [.03, .06, .09, .115, .125, .125, .118, .11, .10, .09, .075, .06, .04], finish, 14, .55, .06, 7))
    out += [ringed(keys, 1.06, .004, .011, edge), ringed(keys, 1.50, .003, .006, edge)]
    out += [limb(eased([(side * .02, 1.055, -.112), (side * .06, .98, -.20), (side * .085, .78, -.315)], 3), [.012, .02, .026, .028, .03, .03, .032], edge, 8, .4) for side in (-1, 1)]
    for i in range(9):
        y = 1.44 - i * .042
        rx, rz, cz, _ = spline(keys, y)
        out.append(lathe([(.0075, 0), (.006, .004), (0, .006)], "#08080a r0.2", (0, y, cz + rz - .001), (90, 0, 0), 8))
    lace = [[(.128 * math.sin(a) * (1 + t * .55) * (1 + .03 * t * math.sin(a * 22)), 1.44 - .075 * t - .02 * t * math.cos(a), .004 + .084 * math.cos(a) * (1 + t * .62) * (1 + .03 * t * math.sin(a * 22))) for a in (math.tau * k / 66 for k in range(66))] for t in (.0, .35, .7, 1.0)]
    out.append(web([[(x * (.5 + .5 * i / 3), y, z * (.72 + .28 * i / 3)) for x, y, z in row] for i, row in enumerate(lace)], edge))
    shade(out, .07, .7)
    if not stand:
        for thing in out: # On a hanger it is flat, and hangs from y = 1.6.
            bend_world(thing, lambda p: Vector((p.x * .86, p.y + .07, p.z * .36)))
        out += hanger(1.53 + .055, .30)
    return out


def bend_world(thing, how):
    """As `bend`, but where the thing stands."""
    turn = thing.matrix_world.copy()
    for dot in thing.data.vertices:
        at = turn @ dot.co
        dot.co = game(*how(Vector((at.x, at.z, -at.y))))
    thing.matrix_world = Matrix()
    thing.data.update()
    return thing


# --- Linen

def cloth_square(w=1.2, d=.9, fall=.3, y=.75, finish=LINEN, seed=1, amount=.016, hang=1.0, count=132):
    """A cloth over a table w by d: its top at y, its corners in deep folds."""
    path, per = [], w * 2 + d * 2
    corner = .03
    outline = rounded(w, d, corner, steps=2)
    # Even steps round the edge, closer at the corners.
    steps = []
    loop = [*outline, outline[0]]
    for (ax, az), (bx, bz) in zip(loop, loop[1:]):
        long = math.hypot(bx - ax, bz - az)
        n = max(1, round(long / per * count))
        steps += [(ax + (bx - ax) * k / n, az + (bz - az) * k / n) for k in range(n)]
    rows = [[(x * k, y, z * k) for x, z in steps] for k in (.02, .5, .94)]
    rows += [[(x, y - .003, z) for x, z in steps]]
    levels = 6
    for i in range(1, levels + 1):
        t = i / levels
        row, s = [], 0
        for j, (x, z) in enumerate(steps):
            near = math.hypot(w / 2 - abs(x), d / 2 - abs(z)) # From the corner
            at_corner = math.exp(-(near / .10) ** 2)
            s = math.atan2(z / d, x / w)
            wave = math.sin(s * 11 + seed) * .55 + math.sin(s * 19 + seed * 2.3) * .45
            out_ = .010 + t * amount * (1.0 + wave) + t * at_corner * .055
            fold = t * .030 * math.exp(-((near - .075) / .035) ** 2) # The hollow beside each corner
            k = out_ - fold
            nx, nz = (1 if abs(x) > w / 2 - corner - .001 else 0) * math.copysign(1, x), (1 if abs(z) > d / 2 - corner - .001 else 0) * math.copysign(1, z)
            size = math.hypot(nx, nz) or 1
            row.append((x + nx / size * k, y - .003 - fall * t * (1 + hang * .16 * at_corner), z + nz / size * k))
        rows.append(row)
    rows.append([(x * .985, yy + .006, z * .985) for x, yy, z in rows[-1]])
    cloth = web(rows, finish, caps=(True, False), angle=80)
    return shade([cloth], .05, .6) or [cloth]


def bed_cover(finish, seed):
    """A blanket over a bed 1.0 by 1.5, its top at 0.56."""
    return cloth_square(1.0, 1.5, .28, .56, finish, seed, .014, .12, 120)


def sheeted():
    """Something as tall as a person under a dust sheet, 1.72 high."""
    keys = [(1.72, .03, .03, 0, 0), (1.69, .085, .08, 0, 0), (1.60, .118, .110, 0, .01), (1.48, .125, .115, 0, .03), (1.36, .235, .165, 0, .03), (1.2, .285, .215, 0, .05), (.8, .31, .27, 0, .08), (.3, .37, .34, 0, .10), (.012, .45, .42, 0, .11)]
    return [frock(keys, "#c9c3b2 r0.95", rows=34, columns=72, folds=8, seed=4)]


def cloth_round(r=.5, fall=.42, y=.75, finish=LINEN, folds=9, seed=0, amount=.045):
    """A cloth over a round table."""
    count = 108
    rows = [[(r * k * math.sin(a), y, r * k * math.cos(a)) for a in (math.tau * j / count for j in range(count))] for k in (.02, .5, .93)]
    rows.append([(r * .995 * math.sin(a), y - .004, r * .995 * math.cos(a)) for a in (math.tau * j / count for j in range(count))])
    for i in range(1, 9):
        t = i / 8
        row = []
        for j in range(count):
            a = math.tau * j / count
            wave = math.sin(a * folds + seed) + .35 * math.sin(a * folds * 2 + 1) + .25 * math.sin(a * 5 + seed)
            k = r + .006 + amount * (t ** .8) * (wave + .15)
            row.append((k * math.sin(a), y - .004 - fall * t * (1 + .02 * math.sin(a * 4)), k * math.cos(a)))
        rows.append(row)
    rows.append([(x * .985, yy + .006, z * .985) for x, yy, z in rows[-1]])
    cloth = web(rows, finish, caps=(True, False), angle=80)
    shade([cloth], .06, .65)
    return [cloth]


def skirt(w=1.46, d=.30, high=.68, tone="e9a9a0"):
    """The gathered satin round the front of a dressing table, from its left end to its right, and a ruffle over it."""
    out = []
    for low, top, gathers, amount, flare in ((.0, high, 62, .011, .035), (high - .13, high + .012, 74, .009, .028)):
        rows = []
        for i in range(6):
            t = i / 5
            y = top + (low - top) * t
            row = []
            for j in range(187):
                s = j / 186 * 2 - 1
                a = s * math.pi / 2
                x = w / 2 * math.copysign(abs(math.sin(a)) ** .72, a)
                z = d * math.cos(a) ** .5 if abs(s) < 1 else 0
                n = Vector((x / (w / 2) ** 2, 0, z / d ** 2)).normalized() if abs(s) < 1 else Vector((math.copysign(1, s), 0, 0))
                wave = math.sin(s * gathers * math.pi / 2 + .5 * math.sin(s * 9)) + .3 * math.sin(s * gathers * 1.3)
                k = amount * (.45 + .55 * t) * wave + flare * t + (.012 if low else 0)
                row.append((x + n.x * k, y, z + n.z * k))
            rows.append(row)
        out.append(web(rows, f"#{tone} r0.35", around=False, angle=80))
    shade(out, .03, .7)
    return out


# --- For the table

def handle_of(cx, y, out_, tall, r, finish):
    """A bent handle at +X, from high on the side to low."""
    path = eased([(cx - .004, y + tall / 2, 0), (cx + out_ * .55, y + tall * .56, 0), (cx + out_, y + tall * .22, 0), (cx + out_ * .82, y - tall * .20, 0), (cx - .004, y - tall / 2, 0)], 4)
    return limb(path, [r * (1.15 - .35 * math.sin(math.pi * i / (len(path) - 1))) for i in range(len(path))], finish, 7, .8)


def cup(finish=CHINA, tea=None, rim=None):
    """A cup 0.084 across and 0.058 high, its handle at +X."""
    out = [lathe([(0, .004), (.019, .004), (.0205, 0), (.0225, 0), (.0225, .005), (.031, .014), (.0385, .032), (.0420, .0565), (.0425, .058), (.0412, .058), (.0370, .032), (.028, .014), (0, .008)], finish, sides=26, crease=60), handle_of(.0385, .036, .021, .030, .0029, finish)]
    if rim:
        out.append(lathe([(.0426, .0562), (.0428, .0580), (.0414, .0585)], rim, sides=26))
    if tea:
        out.append(lathe([(.0395, .046), (0, .0463)], tea, sides=20))
    return out


def saucer(finish=CHINA, rim=None):
    out = [lathe([(0, .003), (.030, .003), (.032, 0), (.035, 0), (.036, .004), (.060, .010), (.0735, .016), (.074, .0175), (.0715, .0175), (.056, .0115), (.028, .0065), (.026, .0055), (0, .0055)], finish, sides=30, crease=60)]
    return out + ([lathe([(.0742, .0158), (.0744, .0178), (.0718, .0181)], rim, sides=30)] if rim else [])


def tall_pot(finish="#3b5f7c r0.35", edge="#17212b r0.35", chips=True):
    """An enamel coffee pot, 0.21 high, its spout at -X and its handle at +X."""
    body = lathe([(0, .002), (.060, .0), (.064, .004), (.062, .03), (.053, .09), (.045, .135), (.0445, .148), (.047, .150)], finish, sides=26)
    lid = lathe([(.047, .150), (.046, .156), (.036, .168), (.014, .176), (.008, .178), (.0065, .186), (.011, .193), (.0105, .201), (0, .205)], finish, sides=24)
    spout = limb(eased([(-.052, .040, 0), (-.078, .062, 0), (-.090, .100, 0), (-.108, .132, 0)], 3), [.020, .0185, .017, .0155, .014, .0125, .0115, .0105, .0098, .0095], finish, 10)
    out = [body, lid, spout, handle_of(.046, .085, .042, .085, .0055, finish)]
    out += [lathe([(.0632, .0), (.0652, .003), (.0632, .006)], edge, sides=26), lathe([(.0462, .148), (.0485, .1505), (.0462, .153)], edge, sides=24)]
    if chips:
        dark = linear("20242a")
        for thing in out[:4]:
            tint(thing, lambda at, c: dark if noise.noise(at * 55) > .52 else c)
    return out


def jug(finish=CHINA):
    """A cream jug, 0.09 high, its lip at -X."""
    body = lathe([(0, .003), (.022, .003), (.024, 0), (.027, .002), (.034, .018), (.0355, .036), (.029, .058), (.0255, .070), (.031, .088), (.0295, .088), (.0235, .070), (.027, .056), (.032, .034), (.022, .010), (0, .008)], finish, sides=24, crease=70)
    bend(body, lambda p: Vector((p.x - (.016 * max(0, -p.x / .03) ** 2 * max(0, (p.y - .066) / .022)), p.y + .006 * max(0, -p.x / .03) * max(0, (p.y - .066) / .022), p.z * (1 - .25 * max(0, -p.x / .03) * max(0, (p.y - .066) / .022)))))
    return [body, handle_of(.028, .056, .024, .042, .0032, finish)]


def siphon():
    """A soda siphon in wire mesh: 0.33 high, its spout at +Z and the lever over it."""
    glass = lathe([(0, 0), (.044, 0), (.051, .006), (.052, .02), (.052, .150), (.049, .172), (.036, .200), (.024, .218), (.021, .232), (.021, .240), (0, .240)], "#5f9a92 r0.2", sides=28)
    low, high = linear("9fc6bd"), linear("4d857e")
    tint(glass, lambda at, c: low.lerp(high, .5 + .5 * math.sin(at.y * 24 + 1)) if at.y < .175 else linear("8dbab2"))
    out = [glass]
    for turn in (-1, 1): # Woven wire
        for k in range(16):
            path = [(.0528 * math.sin(a), y, .0528 * math.cos(a)) for a, y in ((math.tau * k / 16 + turn * i * .26, .018 + i * .019) for i in range(8))]
            out.append(tube(path, .0008, STEEL, sides=3))
    out += [lathe([(.0525, y - .003), (.0545, y - .001), (.0545, y + .001), (.0525, y + .003)], STEEL, sides=28) for y in (.016, .153)]
    head = lathe([(.0225, .222), (.025, .226), (.025, .240), (.020, .246), (.018, .262), (.021, .268), (.021, .286), (.015, .294), (.009, .298), (.008, .306), (0, .307)], STEEL, sides=20)
    spout = limb(eased([(0, .278, .014), (0, .284, .040), (0, .280, .062), (0, .258, .074)], 3), [.0105, .0095, .0085, .0078, .0072, .0068, .0064, .006, .0056, .0054], STEEL, 9)
    lever = limb(eased([(0, .303, -.006), (0, .309, .022), (0, .306, .050), (0, .296, .074)], 3), [.0075, .008, .0085, .009, .0095, .0098, .010, .0098, .009, .007], STEEL, 8, .45)
    return out + [head, spout, lever, lathe([(0, -.010), (.0042, -.010), (.0042, .010), (0, .010)], STEEL, (0, .302, 0), (0, 0, 90), 8)]


def mug(tone="e8e4d6", edge="26406a"):
    """A tin mug, enameled: 0.084 across and 0.08 high, its handle at +X."""
    body = lathe([(0, .002), (.037, .0), (.0395, .004), (.041, .078), (.0395, .078), (.0375, .006), (0, .006)], f"#{tone} r0.35", sides=24, crease=60)
    dark = linear("23242a")
    tint(body, lambda at, c: dark if noise.noise(at * 60 + Vector((3, 1, 2))) > .55 else c)
    return [body, lathe([(.0395, .0765), (.0412, .0765), (.0418, .079), (.0405, .081), (.0390, .079)], f"#{edge} r0.35", sides=24), handle_of(.041, .042, .026, .044, .0036, f"#{edge} r0.35")]


def milk_bottle():
    """An empty bottle with a printed dairy band and a little milk left: 0.24 high."""
    glass = lathe([(0, .002), (.036, 0), (.041, .004), (.042, .012), (.042, .120), (.039, .142), (.026, .176), (.0205, .196), (.0200, .212), (.0245, .216), (.0250, .226), (.0225, .230), (.0185, .230), (.0185, .200), (0, .196)], "#b7c4c0 r0.2", sides=24)
    milk, clear, dim = linear("e9e6da"), linear("aebcb8"), linear("7f908c")
    tint(glass, lambda at, c: milk if at.y < .020 else (clear.lerp(dim, .5 + .5 * math.sin(math.atan2(at.x, at.z) * 3))))
    return [glass, lathe([(.0422, .070), (.0428, .072), (.0428, .096), (.0422, .098)], "#8a2a22 r0.35", sides=24)]


# --- Carved, cast and stitched

def tall_cat():
    """The fourteenth guest: a tall black cat of polished wood on a brass foot, with a napkin round its neck. 0.72 high."""
    t = Toy((-1.9, -.1, -2.0), (1.9, 7.4, 2.0), .062)
    c = t.clay
    c.egg((0, 1.15, -.10), (1.10, 1.10, 1.12), .15)
    c.bone((0, 1.4, -.05), (0, 5.1, .02), .98, .44, .3)
    c.egg((0, 3.6, .22), (.66, .95, .56), .3)
    for side in (-1, 1):
        c.egg((side * .78, .95, -.10), (.46, .82, .90), .15)
        c.egg((side * .82, .32, .75), (.26, .20, .50), .08)
        c.chain([(side * .46, 3.9, .42, .26), (side * .47, 2.9, .80, .23), (side * .44, 1.5, 1.03, .20), (side * .44, .55, 1.12, .19)], .12)
        c.egg((side * .44, .36, 1.28), (.25, .17, .40), .07)
    c.egg((0, 5.72, .10), (.80, .64, .68), .12)
    c.egg((0, 5.46, .62), (.35, .24, .30), .12)
    for side in (-1, 1):
        c.egg((side * .36, 5.62, .40), (.34, .30, .30), .12) # Cheeks
        c.bone((side * .46, 6.05, .08), (side * .66, 6.92, .02), .27, .045, .08)
    c.chain([(-.55, .35, -1.05, .19), (-1.35, .36, -.75, .18), (-1.52, .36, .25, .17), (-1.05, .38, 1.15, .155), (-.55, .40, 1.62, .11)], .06)
    t.skin("17120f", 3000, .2)
    out = soft(t.out, dark=.6)
    brass = "#b08a45 r0.35 m0.85"
    out.append(lathe([(0, 0), (.160, 0), (.166, .006), (.160, .018), (.150, .026), (0, .027)], brass, sides=40))
    for side in (-1, 1):
        out += [lathe([(.0165, -.003), (.0145, .002), (.008, .006), (0, .007)], "#9fc27a r0.2", (side * .0345, .582, .069), (82, side * 27, 0), 18), box((.0032, .021, .003), (side * .0372, .5715, .0745), "#070606 r0.2", .001, (0, side * 27, 0))]
        out += [tube(eased([(side * .020, .548 - i * .006, .088), (side * .070, .556 - i * .012, .088), (side * .108, .552 - i * .019, .072)], 3), .0009, brass, sides=4) for i in range(3)]
    out.append(lathe([(.008, 0), (.005, .004), (0, .005)], brass, (0, .561, .0905), (75, 0, 0), 10))
    # The napkin: a roll round the neck, a point in front and a knot behind.
    roll = [[((.052 + r * math.cos(b_)) * (1 + .03 * math.sin(a * 7)) * math.sin(a), .492 + .013 * math.cos(a) * -1 + r * math.sin(b_), .004 + (.052 + r * math.cos(b_)) * (1 + .03 * math.sin(a * 7)) * math.cos(a)) for a in (math.tau * k / 40 for k in range(40))] for b_, r in ((math.tau * j / 9, .0135) for j in range(10))]
    linen = "#efe9da r0.75"
    out.append(web(roll, linen))
    rows = []
    for i in range(9):
        t_ = i / 8
        wide = .062 * (1 - t_ ** 1.6) + .003
        row = []
        for j in range(15):
            u = j / 14 * 2 - 1
            row.append((u * wide, .492 - .19 * t_ + .010 * (1 - abs(u)) * t_, .068 - .012 * u * u * (1 - t_) + .024 * math.sin(t_ * 1.7) + .0045 * math.sin(u * 7 + t_ * 2) * (1 - .4 * t_)))
        rows.append(row)
    front = web(rows, linen, around=False, angle=80)
    modify(front, "SOLIDIFY", thickness=.003)
    out.append(front)
    for side in (-1, 1):
        out.append(limb(eased([(side * .004, .492, -.058), (side * .035, .502, -.085), (side * .075, .472, -.094)], 3), [.010, .016, .020, .022, .021, .017, .006], linen, 8, .35))
    out.append(limb([(-.012, .492, -.062), (0, .494, -.068), (.012, .492, -.062)], [.009, .014, .009], linen, 8))
    return out


def barrel(open_top=False, r=.32, high=.88):
    """An oak barrel of staves with iron hoops, standing. Its heads are set in, and an open one is dark inside."""
    rng = random.Random(3)
    staves = 20
    out = []
    bulge = lambda t: r * (1 - .105 * (2 * t - 1) ** 2 - .004)
    rows = []
    columns = staves * 3
    for t in (0, .03, .18, .34, .5, .66, .82, .97, 1.0):
        ring = []
        for j in range(columns):
            a = math.tau * j / columns
            seam = j % 3 == 0
            k = bulge(t) - (.0045 if seam else 0) - (.004 if t in (0, 1.0) else 0)
            ring.append((k * math.sin(a), high * t, k * math.cos(a)))
        rows.append(ring)
    lip = bulge(1) - .024
    rows += [[(lip * math.sin(a), high, lip * math.cos(a)) for a in (math.tau * j / columns for j in range(columns))], [(lip * math.sin(a), high - .035, lip * math.cos(a)) for a in (math.tau * j / columns for j in range(columns))]]
    if open_top:
        rows.append([(lip * .93 * math.sin(a), .20, lip * .93 * math.cos(a)) for a in (math.tau * j / columns for j in range(columns))])
    foot = [[(lip * k * math.sin(a), y, lip * k * math.cos(a)) for a in (math.tau * j / columns for j in range(columns))] for k, y in ((1, .035), (1, 0))]
    body = web([*foot, *rows], "#8a6238 r0.75", caps=(True, True), angle=25)
    tones = [linear(rng.choice(("8e663b", "7c5730", "966f43", "84603a", "715028"))) for _ in range(staves)]
    dark = linear("33230f")

    def grain(at, color):
        k = math.atan2(at.x, at.z) / math.tau * staves
        color = tones[int(math.floor(k + staves)) % staves]
        near = abs(k - round(k))
        inner = math.hypot(at.x, at.z) < lip * 1.01 and at.y > high * .2
        color = color * (.88 + .22 * noise.noise(Vector((k * 6, at.y * 3, 0))))
        if inner and open_top and at.y < high - .04:
            return dark
        return color.lerp(dark, max(0, 1 - near * 14) * .75 + max(0, .22 * noise.noise(at * 7)))
    tint(body, grain)
    out.append(body)
    if not open_top: # The boards of the head
        for i in range(5):
            x = (i - 2) * lip * .4
            half = math.sqrt(max(0, lip ** 2 - (abs(x) + .001) ** 2)) * .97 if abs(i - 2) < 2 else lip * .60
            board = box((lip * .392, .010, half * 2), (x * (1 if abs(i - 2) < 2 else .985), high - .025, 0), "#8a6238 r0.75", .002)
            tint(board, lambda at, c, k=i: tones[k] * (.95 + .25 * noise.noise(Vector((at.x * 40, at.z * 5, k)))))
            out.append(board)
    for t in (.045, .15, .29, .71, .85, .955):
        k = bulge(t)
        wide = .020
        slope = (bulge(t + .02) - bulge(t - .02)) * wide / .04 / high
        hoop = lathe([(k - .004, -wide), (k + .0035 - slope, -wide), (k + .0035 + slope, wide), (k - .004, wide)], "#3a3836 r0.5", (0, high * t, 0), sides=26)
        rust = linear("5c3a26")
        tint(hoop, lambda at, c: c.lerp(rust, max(0, min(1, noise.noise(at * 14) * 1.4 + .15))))
        out.append(hoop)
        a = .4 + t * 3
        out.append(lathe([(.006, 0), (.005, .003), (0, .004)], "#4a4846 r0.5", ((k + .003) * math.sin(a), high * t, (k + .003) * math.cos(a)), (90, math.degrees(a), 0), 7))
    shade(out, .06, .55)
    return out


def slat_crate():
    """An open crate from a market, of thin rough slats nailed to corner posts: 0.6 by 0.24 by 0.42."""
    rng = random.Random(9)
    out = []
    w, h, d = .6, .24, .42
    wood = ("#b08a58 r0.75", "#a07a4a r0.75", "#bb9767 r0.75")

    def slat(size, at, turn=(0, 0, 0)):
        one = box(size, at, rng.choice(wood), .0025, turn, 1)
        shift = rng.uniform(0, 9)
        tint(one, lambda p, c: c * (.86 + .3 * noise.noise(Vector((p.x * (4 if size[0] > .1 else 60) + shift, p.y * 60, p.z * (4 if size[2] > .1 else 60))))))
        out.append(one)
    for i in range(5):
        slat((w - .01, .009, d / 5 - .010), (0, .002, (i - 2) * d / 5))
    for x in (-1, 1):
        for z in (-1, 1):
            slat((.030, h - .004, .030), (x * (w / 2 - .028), .010, z * (d / 2 - .028)))
    for k in range(3):
        y, high = .012 + k * h / 3, h / 3 - .016
        for z in (-1, 1):
            slat((w + rng.uniform(-.006, .004), high, .009), (rng.uniform(-.003, .003), y + rng.uniform(-.003, .003), z * (d / 2 - .006)), (0, 0, rng.uniform(-.5, .5)))
        for x in (-1, 1):
            slat((.009, high, d - .022), (x * (w / 2 - .006), y + rng.uniform(-.003, .003), 0))
        for x in (-1, 1):
            for z in (-1, 1):
                out += [lathe([(.0035, 0), (0, .002)], "#4a4642 r0.5", (x * (w / 2 - .024 - dx), y + high / 2, z * (d / 2 - .0012)), (z * 90, 0, 0), 5) for dx in (0, .012)]
    shade(out, .04, .6)
    return out


def open_sack(full="f3eee2"):
    """A sack of flour standing with its top rolled down: 0.44 across, 0.5 high."""
    rows = []
    for y, r, deep in ((0, .165, .03), (.012, .192, .03), (.07, .213, .02), (.16, .218, .02), (.27, .208, .03), (.35, .196, .045), (.405, .190, .05), (.43, .206, .04), (.455, .228, .035), (.480, .236, .03), (.500, .226, .03), (.508, .208, .03), (.498, .190, .03), (.455, .180, .02)):
        rows.append([(r * (1 + deep * (math.sin(a * 5 + y * 9) * .6 + math.sin(a * 13 + y * 21) * .4)) * math.sin(a), y + (.012 * math.sin(a * 3 + 1) if y > .4 else 0), r * (1 + deep * (math.sin(a * 5 + y * 9) * .6 + math.sin(a * 13 + y * 21) * .4)) * math.cos(a)) for a in (math.tau * k / 56 for k in range(56))])
    bag = web(rows, "#cdb990 r0.95", caps=(True, False), angle=80)
    pale, dim = linear("d8c7a0"), linear("a58f66")
    tint(bag, lambda at, c: pale.lerp(dim, max(0, min(1, .4 + .9 * noise.noise(at * 6) + .25 * noise.noise(at * 90)))))
    heap = lathe([(.186, .455), (.150, .468), (.090, .492), (.035, .505), (0, .506)], f"#{full} r0.95", sides=26)
    rumple(heap, .008, .06, 2)
    shade([bag, heap], .07, .6)
    return [bag, heap]


def toque():
    """A cook's tall hat, 0.27 high."""
    band = lathe([(.094, 0), (.096, .001), (.098, .085), (.096, .088)], "#efece2 r0.75", sides=36)
    rows = []
    for y, r, deep in ((.082, .0965, .0), (.10, .102, .035), (.15, .118, .05), (.20, .135, .06), (.235, .138, .07), (.258, .118, .09), (.268, .075, .12), (.266, .030, .10), (.262, .006, .0)):
        rows.append([(r * (1 + deep * math.sin(a * 19 + y * 6)) * math.sin(a), y + .004 * math.sin(a * 3), r * (1 + deep * math.sin(a * 19 + y * 6)) * math.cos(a)) for a in (math.tau * k / 114 for k in range(114))])
    crown = web(rows, "#efece2 r0.75", caps=(False, True), angle=80)
    bend(crown, lambda p: Vector((p.x + .02 * max(0, p.y - .1) / .16, p.y - .012 * max(0, p.x) / .1 * (p.y > .2), p.z)))
    shade([band, crown], .03, .65)
    return [band, crown]


def folding_camera():
    """A pocket camera with its bed down and its bellows out: 0.165 wide, 0.09 high. The lens looks to +Z."""
    skin, metal = "#191819 r0.75", STEEL
    out = [box((.158, .082, .030), (0, .004, -.030), skin, .010, steps=3), box((.074, .004, .084), (0, .004, .020), skin, .0015), box((.066, .002, .078), (0, .008, .020), metal, .0005)]
    out += [tube([(-.079, .004 + h, -.030), (.079, .004 + h, -.030)], .0045, metal, sides=6) for h in (.0, .082)]
    for i in range(7): # Bellows
        z, k = -.012 + i * .009, 1 - i * .055
        out.append(box((.066 * k, .066 * k, .0055), (0, .046 - .033 * k, z), "#231310 r0.75", .0015, steps=1))
    board = box((.046, .056, .004), (0, .016, .053), "#141416 r0.5", .001)
    out.append(board)
    out += [lathe([(.019, 0), (.019, .008), (.016, .010), (.0155, .014), (.011, .015), (.010, .010), (0, .009)], metal, (0, .046, .056), (90, 0, 0), 22), lathe([(.0098, .0095), (.006, .0125), (0, .0135)], "#22304a r0.2", (0, .046, .056), (90, 0, 0), 16)]
    out += [lathe([(.004, 0), (.004, .010), (0, .011)], metal, (x, .071, .054), sides=8) for x in (-.012, .012)]
    out += [box((.018, .014, .014), (.0, .088, -.032), metal, .002), box((.010, .008, .002), (0, .091, -.0245), "#15202c r0.2", .0005), lathe([(.009, 0), (.009, .006), (.007, .007), (0, .007)], metal, (.055, .0865, -.030), sides=14), lathe([(.009, 0), (.009, .006), (.007, .007), (0, .007)], metal, (-.055, .0865, -.030), sides=14)]
    out.append(limb(eased([(-.082, .020, -.030), (-.094, .040, -.030), (-.094, .055, -.030), (-.082, .075, -.030)], 3), .006, "#3a2218 r0.75", 6, .35))
    shade(out, .02, .5)
    return out


def chapel_camera():
    """An instant camera of about 1960 with a flash bowl. Its middle is at 0, its lens looks to -Z, and its bracket reaches the tripod 0.17 below."""
    cream, hide, dark = "#ecdcb6 r0.35", "#5a2a18 r0.75", "#17130f r0.5"
    out = [box((.25, .155, .085), (0, -.085, .035), cream, .016, steps=3), box((.254, .105, .089), (0, -.065, .035), hide, .012, steps=2), box((.262, .012, .096), (0, -.093, .035), STEEL, .004), box((.254, .008, .089), (0, .066, .035), STEEL, .003)]
    out += [box((.150, .118, .012), (0, -.055, -.014), dark, .004), box((.156, .008, .012), (0, -.063, -.015), STEEL, .002)] # The open front and its bed
    out.append(box((.105, .006, .13), (0, -.064, -.075), cream, .002))
    for i in range(9):
        k = 1 - i * .055
        out.append(box((.118 * k, .100 * k, .0065), (0, .005 - .050 * k, -.026 - i * .0115), "#1b1517 r0.75", .002, steps=1))
    out.append(box((.074, .082, .008), (0, -.040, -.137), STEEL, .004))
    out += [lathe([(.031, 0), (.031, .010), (.028, .012), (.027, .024), (.023, .027), (.019, .028), (.017, .018), (0, .017)], dark, (0, .002, -.141), (-90, 0, 0), 26), lathe([(.0312, .003), (.0325, .0045), (.0312, .006)], STEEL, (0, .002, -.141), (-90, 0, 0), 26), lathe([(.0165, .0175), (.010, .023), (0, .0245)], "#26365a r0.2", (0, .002, -.141), (-90, 0, 0), 18)]
    out += [box((.058, .026, .050), (-.035, .070, .030), cream, .006), box((.040, .016, .003), (-.035, .075, .004), "#18222e r0.2", .001), lathe([(.013, 0), (.013, .010), (.010, .012), (0, .012)], STEEL, (.075, .074, .035), sides=16), lathe([(.006, .0), (.006, .010), (0, .011)], "#a02c22 r0.35", (.040, .074, .035), sides=10)]
    # The flash on its bracket
    out += [limb(eased([(.10, -.09, .03), (.165, -.085, .03), (.205, -.04, .03), (.21, .06, .03)], 3), .009, STEEL, 8), lathe([(0, .03), (.017, .03), (.018, .04), (.018, .150), (.014, .158), (0, .158)], cream, (.21, .0, .03), sides=16)]
    bowl = lathe([(.012, 0), (.030, .004), (.062, .020), (.086, .046), (.088, .050), (.084, .049), (.058, .026), (.026, .010), (0, .008)], STEEL, (.21, .200, .028), (-90, 0, 0), 30)
    out += [bowl, lathe([(.0, -.018), (.016, -.016), (.018, .0), (0, .002)], cream, (.21, .200, .028), (-90, 0, 0), 14)]
    out += [lathe([(0, -.170), (.034, -.170), (.036, -.160), (.022, -.150), (.018, -.120), (.040, -.108), (.040, -.092), (0, -.090)], STEEL, (0, 0, .035), sides=20), limb(eased([(.02, -.135, .05), (.06, -.150, .10), (.09, -.20, .20)], 3), .0055, STEEL, 7), limb([(.088, -.196, .19), (.105, -.232, .27)], [.010, .012], dark, 9)]
    for thing in out[1:2]:
        rumple(thing, .0008, .004)
    shade(out, .03, .55)
    return out


def box_iron():
    """A cast flat iron, 0.17 long with its point to +Z, 0.13 high."""
    sole = cut_out([(-.045, -.070), (.045, -.070), (.050, -.02), (.042, .035), (.022, .078), (0, .098), (-.022, .078), (-.042, .035), (-.050, -.02)], .034, IRON, (0, .018, 0), (90, 0, 0), .005)
    top = lathe([(0, 0), (.028, 0), (.024, .008), (.010, .012), (0, .012)], IRON, (0, .034, .035), sides=14)
    arm = limb(eased([(0, .038, .048), (0, .072, .062), (0, .108, .048), (0, .115, .02)], 3), [.0095, .009, .0085, .008, .008, .008, .008, .008, .008, .008], IRON, 9)
    back = limb(eased([(0, .038, -.048), (0, .072, -.062), (0, .108, -.048), (0, .115, -.02)], 3), [.0095, .009, .0085, .008, .008, .008, .008, .008, .008, .008], IRON, 9)
    grip = limb([(0, .114, -.052), (0, .116, -.045), (0, .117, -.02), (0, .118, .0), (0, .117, .02), (0, .116, .045), (0, .114, .052)], [.008, .0135, .0155, .016, .0155, .0135, .008], "#6a4326 r0.5", 12)
    rust = linear("5a3420")
    for thing in (sole, top, arm, back):
        rumple(thing, .0006, .006)
        tint(thing, lambda at, c: c.lerp(rust, max(0, min(1, noise.noise(at * 45) * 1.6))))
    return [sole, top, arm, back, grip]


def lunch_pail():
    """A workman's tin lunch box with a rounded lid, 0.28 wide."""
    tin = "#4a5a5e r0.5"
    half = [(-.075, 0), (.075, 0), (.075, .105)] + [(.075 * math.cos(a), .105 + .062 * math.sin(a)) for a in (math.pi * k / 12 for k in range(1, 12))] + [(-.075, .105)]
    out = [cut_out(half, .27, tin, turn=(0, 90, 0), r=.005)]
    out += [box((.274, .005, .156), (0, .102, 0), tin, .002), box((.274, .006, .156), (0, .004, 0), tin, .002)]
    for x in (-.085, .085):
        out += [box((.022, .034, .004), (x, .088, .077), STEEL, .001), tube([(x - .009, .092, .081), (x - .009, .116, .083), (x + .009, .116, .083), (x + .009, .092, .081)], .0018, STEEL, sides=5)]
    out += [limb(eased([(-.055, .166, 0), (-.050, .190, 0), (0, .196, 0), (.050, .190, 0), (.055, .166, 0)], 4), .005, "#17181a r0.5", 8), *[box((.018, .004, .018), (x, .165, 0), STEEL, .001) for x in (-.055, .055)]]
    rust, scuff = linear("6a4028"), linear("9aa4a4")
    for thing in out[:3]:
        tint(thing, lambda at, c: rust if noise.noise(at * 26) > .42 else (scuff if noise.noise(at * 70) > .5 else c))
    return out


def hard_hat():
    """A riveter's pressed hat of about 1930: ridged, with a brim. 0.31 long toward +Z and 0.15 high."""
    shell = "#5c4630 r0.5"
    out = []
    rows = []
    for t, lift in ((0, 0), (.12, .035), (.28, .072), (.45, .102), (.62, .124), (.8, .138), (.97, .144)):
        k = math.sqrt(max(0, 1 - t * t))
        ring = []
        for j in range(48):
            a = math.tau * j / 48
            ridge = .006 * math.exp(-(math.sin(a) * k * 6) ** 2) * (1 if t > .1 else 0) + .0035 * math.exp(-((abs(math.sin(a) * k) - .45) * 9) ** 2) * (t > .1)
            ring.append((.106 * k * math.sin(a), .012 + lift + ridge, .130 * k * math.cos(a)))
        rows.append(ring)
    out.append(web(rows, shell, caps=(False, True)))
    brim = [[((.106 + g * (1 + .25 * max(0, math.cos(a)))) * math.sin(a), y + .005 * math.cos(a * 2), (.130 + g * (1 + .35 * max(0, math.cos(a)))) * math.cos(a)) for a in (math.tau * j / 48 for j in range(48))] for g, y in ((-.002, .018), (.014, .010), (.030, .003), (.032, .0015), (.030, .0), (.0, .005))]
    out += [web(brim, shell), tube([(.1075 * math.sin(a), .022, .1315 * math.cos(a)) for a in (math.tau * j / 32 for j in range(33))], .0045, "#2a1c12 r0.75", sides=6)]
    out.append(lathe([(.104, .014), (0, .016)], "#17110c r0.75", sides=24))
    for side in (-1, 1): # A bracket for the lamp in front, and rivets
        out += [lathe([(.004, 0), (.003, .002), (0, .003)], BRASS, (side * .020, .066, .1315), (75, 0, 0), 8), lathe([(.004, 0), (.003, .002), (0, .003)], BRASS, (side * .104, .035, .0), (0, 0, -side * 80), 8)]
    out.append(box((.052, .030, .003), (0, .044, .1345), BRASS, .001, (-14, 0, 0)))
    dirt = linear("2c2118")
    for thing in out[:2]:
        rumple(thing, .0012, .02)
        tint(thing, lambda at, c: c.lerp(dirt, max(0, min(1, .5 * noise.noise(at * 22) + .35 * noise.noise(at * 80) + .15))))
    shade(out, .03, .5)
    return out


def dead_fern(seed=3, fronds=13, reach=.27, tall=.2):
    """What is left of a fern: brown fronds that hang over the rim of a pot. It grows from y = 0."""
    rng = random.Random(seed)
    out = []
    tones = ("#6b5a32 r0.95", "#544a26 r0.95", "#7a6a3e r0.95")
    dots, faces, shades = [], [], []
    for k in range(fronds):
        a = k * 2.4 + rng.uniform(-.2, .2)
        far, high = reach * rng.uniform(.7, 1.1), tall * rng.uniform(.6, 1.15)
        way, side = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0, math.cos(a)))
        path = [Vector(p) for p in eased([(0, 0, 0), tuple(way * far * .42 + Vector((0, high, 0))), tuple(way * far * .85 + Vector((0, high * .72, 0))), tuple(way * far * 1.12 + Vector((0, -.02 - .08 * rng.random(), 0)))], 6)]
        out.append(limb([tuple(p) for p in path], [.0028 * (1 - .7 * i / len(path)) for i in range(len(path))], tones[k % 3], 4))
        for i in range(3, len(path) - 1):
            t = i / len(path)
            size = .050 * math.sin(math.pi * min(1, t * 1.15 + .02)) ** .7 * rng.uniform(.7, 1.1)
            ahead = (path[i + 1] - path[i]).normalized()
            for s in (-1, 1):
                if rng.random() < .13: # Fallen
                    continue
                tip = path[i] + side * s * size + ahead * size * .35 - Vector((0, size * rng.uniform(.35, .75), 0))
                mid = path[i] + side * s * size * .5 + ahead * size * .30
                n = len(dots)
                dots += [path[i], mid + ahead * .008, tip, mid - ahead * .006]
                faces.append((n, n + 1, n + 2, n + 3))
                shades.append(k % 3)
    for tone in range(3):
        mine = [f for f, s in zip(faces, shades) if s == tone]
        data = bpy.data.meshes.new("leaves")
        spots = [d for f in mine for d in (dots[i] for i in f)]
        count = len(spots)
        both = [tuple(range(i, i + 4)) for i in range(0, count, 4)]
        data.from_pydata([tuple(game(*p)) for p in spots] * 2, [], both + [tuple(i + count for i in f)[::-1] for f in both])
        out.append(sharpen(kit._add("leaves", data, tones[tone]), 20))
    return out


def dead_plant(seed=5, tall=.62):
    """A shrub that dried in its pot: forked bare stems with a few curled leaves. It grows from y = 0."""
    rng = random.Random(seed)
    out, bark = [], "#3a2c1e r0.95"
    leaf_spots = []

    def grow(at, way, long, thick, depth):
        path = [at]
        for _ in range(5):
            way = (way + Vector((rng.uniform(-.22, .22), rng.uniform(-.05, .14), rng.uniform(-.22, .22)))).normalized()
            path.append(path[-1] + way * long / 5)
        out.append(limb([tuple(p) for p in path], [thick * (1 - .55 * i / 5) for i in range(6)], bark, 5))
        if depth:
            for i in (2, 3, 5):
                side = Vector((rng.uniform(-1, 1), rng.uniform(.1, .6), rng.uniform(-1, 1))).normalized()
                grow(path[i], (way * .7 + side).normalized(), long * rng.uniform(.45, .62), thick * .55, depth - 1)
        else:
            leaf_spots.append((path[-1], way))
    for k in range(4):
        a = k * 1.7 + rng.uniform(-.3, .3)
        grow(Vector((.02 * math.cos(a), 0, .02 * math.sin(a))), Vector((.35 * math.cos(a), 1, .35 * math.sin(a))).normalized(), tall * .6 * rng.uniform(.8, 1.1), .0085, 2)
    for i, (at, way) in enumerate(leaf_spots):
        if i % 3 == 0:
            leaf = sheet((.030, .070), ("#5e4526 r0.95", "#4a3a20 r0.95")[i % 2], (0, 0, 0), parts=(3, 5))
            bend(leaf, lambda p: Vector((p.x * (1 - abs(p.z / .036) ** 2.2), .35 * abs(p.x) - 9 * p.z * p.z, p.z)))
            modify(leaf, "SOLIDIFY", thickness=.0012)
            leaf.matrix_world = Matrix.Translation(game(*(at - Vector((0, .025, 0))))) @ turned(rng.uniform(50, 85), rng.uniform(0, 360), 0)
            out.append(leaf)
    return out


def scrub_head(wide=.38, deep=.06, tone="b99a5e", hair=.075):
    """A brush head with standing tufts, its bristles down: the wood's top is at 0.115."""
    out = [box((wide, .030, deep), (0, .085, 0), "#8a5a32 r0.5", .008)]
    rng = random.Random(2)
    nx, nz = round(wide / .021), max(2, round(deep / .02))
    for i in range(nx):
        for j in range(nz):
            x, z = (i + .5) / nx * wide - wide / 2, (j + .5) / nz * deep - deep / 2
            lean = Vector((x / wide * .03 + rng.uniform(-.004, .004), 0, z / deep * .03 + rng.uniform(-.004, .004)))
            tuft = lathe([(.0115, 0), (.0095, .03), (.0065, .088), (0, .088)], f"#{tone} r0.95", (0, 0, 0), sides=6)
            bend(tuft, lambda p: Vector((p.x + x + lean.x * (1 - p.y / .088), p.y, p.z + z + lean.z * (1 - p.y / .088))))
            out.append(tuft)
    shade(out, .03, .6)
    return out


def corn_broom():
    """A besom of straw, sewn flat: 0.32 high, its stick at the top."""
    out = []
    rng = random.Random(6)
    core = lathe([(0, .02), (.130, .02), (.118, .12), (.070, .22), (.028, .29), (.018, .32), (0, .32)], "#a5894e r0.95", sides=26)
    bend(core, lambda p: Vector((p.x, p.y, p.z * .34)))
    pale, dark = linear("bfa362"), linear("7a6232")
    tint(core, lambda at, c: pale.lerp(dark, .5 + .5 * math.sin(math.atan2(at.x, .4 - at.y) * 90)))
    out.append(core)
    for i in range(40): # Straws at the foot
        x, z = rng.uniform(-.128, .128), rng.uniform(-.036, .036)
        out.append(limb([(x * .8, .14, z * .8), (x, .05, z), (x * 1.06, rng.uniform(-.0, .012), z * 1.15)], [.003, .0032, .002], ("#bfa362 r0.95", "#9a7f45 r0.95")[i % 2], 4))
    for y, w in ((.125, .119), (.155, .102), (.185, .086)):
        out.append(tube([(w * math.sin(a), y, w * .37 * math.cos(a)) for a in (math.tau * k / 24 for k in range(25))], .003, "#7a2a20 r0.75", sides=5))
    out.append(lathe([(.020, .29), (.022, .30), (.021, .325), (.014, .335)], "#b0a48a r0.5", sides=12))
    shade(out, .03, .5)
    return out


def tomato():
    """0.075 across."""
    t = lathe([(0, .003), (.009, .001), (.018, .001), (.027, .006), (.034, .015), (.0372, .025), (.0372, .035), (.034, .045), (.027, .053), (.018, .057), (.009, .055), (0, .051)], "#b8281a r0.2", sides=26, crease=80)
    bend(t, lambda p: Vector((p.x * (1 + .035 * math.cos(math.atan2(p.x, p.z) * 5)), p.y, p.z * (1 + .035 * math.cos(math.atan2(p.x, p.z) * 5)))))
    out = [t]
    for k in range(5):
        a = k * math.tau / 5
        out.append(limb([(0, .053, 0), (.010 * math.cos(a), .058, .010 * math.sin(a)), (.021 * math.cos(a), .054, .021 * math.sin(a))], [.0035, .0032, .0008], "#4a7a2c r0.75", 5, .4))
    return out + [limb([(0, .052, 0), (.002, .066, .001)], [.0022, .0028], "#5a7a34 r0.75", 6)]


GOWNS = {"copper": ("b56a42", "bias", 1), "coral": ("d9694f", "full", 2), "ivory": ("e6dabd", "bias", 3), "black": ("131117", "sheath", 4), "blue": ("1b2450", "full", 5)}
MOURNING = {"black": ("131115", "060608"), "gray": ("5a5562", "2c2833"), "red": ("74191f", "2a0c10"), "plum": ("38203a", "1a0e1c"), "ivory": ("ded2b6", "efe8d6")}

if __name__ == "__main__":
    start()
    look_ = "--look" in sys.argv
    if look_:
        (ROOT / "out/look").mkdir(parents=True, exist_ok=True)
        (ROOT / "out/.gdignore").touch()
    if "--things" not in sys.argv:
        nodes = {f"evening_{k}": evening_gown(*v) for k, v in GOWNS.items()}
        nodes |= {f"mourning_{k}": mourning_gown(*v) for k, v in MOURNING.items() if k in ("black", "gray", "ivory")}
        nodes |= {f"hung_{k}": mourning_gown(*v, stand=False) for k, v in MOURNING.items() if k != "ivory"}
        nodes |= {f"small_{k}": mourning_gown(*v, stand=False) for k, v in MOURNING.items() if k != "red"} # The same, for a crowded rail of small dresses.
        for name, things in nodes.items():
            most = 5200 if name.startswith("mourning") else 900 if name.startswith("small") else 3000
            if triangles(things) > most:
                for thing in things:
                    if triangles([thing]) > (60 if name.startswith("small") else 300):
                        modify(thing, "DECIMATE", ratio=most / triangles(things))
            print(name, triangles(things))
        if look_:
            sheet_of(nodes, ROOT / "out/look/evening_gowns.jpg", 5, 360)
        pack("art/models/evening_gowns", nodes, "Evening gowns on hangers and mourning gowns of about 1890", "tools/assets/evening_things.py")
        start()
    nodes = {
        "cloth_square": cloth_square(), "cloth_short": cloth_square(2.2, .82, .2, .85, seed=4), "cloth_long": cloth_square(1.74, .66, .5, .78, seed=6, amount=.022, hang=.3), "cloth_banquet": cloth_square(4.2, 1.2, .72, .765, seed=3, amount=.030, hang=.12, count=230), "cloth_round": cloth_round(), "cloth_round_long": cloth_round(.53, .70, .74, folds=8, amount=.05), "skirt": skirt(),
        "cover_plum": bed_cover("#5a2f4c r0.9", 3), "cover_green": bed_cover("#2f4a38 r0.85", 5), "sheeted": sheeted(),
        "cup": cup(), "cup_tea": cup(tea="#5a2a10 r0.2"), "cup_gold": cup(rim=BRASS), "saucer": saucer(), "saucer_gold": saucer(rim=BRASS), "pot_blue": tall_pot(), "pot_white": tall_pot("#e4dfd0 r0.35", "#26406a r0.35"), "jug": jug(), "siphon": siphon(),
        "mug": mug(), "mug_gray": mug("7f8a8e", "2a2c30"), "milk_bottle": milk_bottle(), "tall_cat": tall_cat(), "barrel": barrel(), "barrel_open": barrel(True), "slat_crate": slat_crate(), "open_sack": open_sack(), "toque": toque(), "folding_camera": folding_camera(), "chapel_camera": chapel_camera(), "iron": box_iron(), "lunch_pail": lunch_pail(),
        "hard_hat": hard_hat(), "dead_fern": dead_fern(), "dead_plant": dead_plant(), "scrub_head": scrub_head(), "corn_broom": corn_broom(), "tomato": tomato()}
    for name, things in nodes.items():
        print(name, triangles(things))
    if look_:
        some = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else list(nodes)
        sheet_of({name: nodes[name] for name in some}, ROOT / "out/look/evening_things.jpg", min(6, len(some)), 330)
    pack("art/models/evening_things", nodes, "Table linen, cups and pots, a siphon, cameras, a wooden cat and small things of an old house", "tools/assets/evening_things.py")
