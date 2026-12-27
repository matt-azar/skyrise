"""The Nor'easter: a wooden coaster in the well at the west side of the pier.

coaster_track.py holds the line of the rails. This file builds the timber under them, the
station, the fences and the train, and writes data/amusement_park/coaster.json for the
script that lays the rails and runs the train (game/props/pier/coaster_ride.gd).
Everything of the ride is in one frame of reference, whose origin is MID on the floor.
"""
import json

import numpy as np
from scipy.spatial.transform import Rotation

from coaster_track import BRAKES, CARS, EAST, HOME, SPACING, STRIKER, UNDER, WEST, Track
from pier_kit import *

MID = np.array([-15.125, 0.0, 0.0])
PAINT, FLAT, BARE = "pier_coaster_paint", "pier_coaster_paint_flat", "#96856a r0.95"
DECK = 0.54 # The platform's height.
PLATFORM = (-12.7, 0.8, -10.45, 8.6) # West, north, east, south.
GATES = (7.85, 3.3) # Beside the front car and the last one.
SPAN = 2.2 # Metres between bents.
dice = np.random.default_rng(1924)

track = Track()


def member(a, c, wide, deep, material, across=None, solid=False, stretch=0.0):
    """A straight timber between two places on the plan. `across` is the way its width faces."""
    a, c = np.asarray(a, float), np.asarray(c, float)
    length = np.linalg.norm(c - a)
    y = (c - a) / length
    across = np.asarray([1.0, 0, 0] if across is None else across, float)
    x = across - y * across.dot(y)
    if np.linalg.norm(x) < 0.05:
        x = np.cross(y, [0, 0, 1.0])
    x /= np.linalg.norm(x)
    turn = Rotation.from_matrix(np.column_stack([x, y, np.cross(x, y)])).as_euler("YXZ", degrees=True)
    m = (a + c) / 2 - MID
    length += stretch
    return b(wide, length, deep, m[0], m[1] - length / 2, m[2], material, turn=[rn(turn[1]), rn(turn[0]), rn(turn[2])], solid=solid)


# --- What the timber must stay out of

def clear(points, own=None):
    """True if no train passes through any of these places. `own` is the sample being held up."""
    points = np.atleast_2d(points)
    lo, hi = points.min(0) - 2.7, points.max(0) + 2.7
    near = np.flatnonzero(((track.at > lo) & (track.at < hi)).all(1))
    if not len(near):
        return True
    away = points[None] - track.at[near, None]
    a = abs(np.einsum("ijk,ik->ij", away, track.right[near]))
    u = np.einsum("ijk,ik->ij", away, track.up[near])
    c = abs(np.einsum("ijk,ik->ij", away, track.along[near]))
    low = np.full(len(near), -UNDER + 0.02)
    if own is not None:
        d = abs(near - own)
        low[np.minimum(d, track.n - d) * track.step < 3.5] = -0.2
    wide = np.where(u < -0.05, 1.05, 1.22)
    return not ((a < wide) & (u > low[:, None]) & (u < 2.22) & (c < 0.3)).any()


def line(a, c, gap=0.2):
    a, c = np.asarray(a, float), np.asarray(c, float)
    n = max(2, int(np.linalg.norm(c - a) / gap) + 1)
    return a + (c - a) * np.linspace(0, 1, n)[:, None]


NO_FEET = [(-11.4, -5.4, -10.2, -2.9), *[(PLATFORM[0] - 0.05, g - 0.62, -12.4, g + 0.62) for g in GATES], (-12.5, -4.4, -10.62, 10.4), (-13.6, -14.1, -10.0, -12.5), (STRIKER[0] - 0.1, STRIKER[1] - 0.1, 0, 20), (-13.3, 9.1, -11.0, 10.5)]


def stands(points):
    """True if a leg may go through these places: inside the well, and out of people's way."""
    x, y, z = np.asarray(points).T
    if (x < -19.78).any() or (x > -10.42).any() or (abs(z) > 14.77).any():
        return False
    if ((x > STRIKER[0] - 0.08) & (z > STRIKER[1] - 0.08) & (y < STRIKER[4] + 0.1)).any():
        return False
    return not any(((x > w) & (x < e) & (z > n) & (z < s_) & (y < 2.9)).any() for w, n, e, s_ in NO_FEET)


def leg(cap, right, out, own):
    """Where a leg can stand to hold up the end of a cap: (foot, top, how far out it is).
    Where another track passes underneath, the cap reaches out over it to a leg beyond."""
    best = None
    for reach in (0.82, 1.05, 1.15, 1.23, 0.5, 0.15, -0.2, 1.45, 1.8, 2.2, 2.6, 3.0, 3.4, 3.8):
        for sweep in (0, 25, -25, 50, -50) if reach > 2 else (0,):
            way = Rotation.from_euler("y", sweep, degrees=True).apply(out)
            top = cap + (right if reach < 1 else way) * reach
            top[1] = top[1] - 0.08 if reach < 1 else min(cap[1], cap[1] + right[1] * 0.9) - 0.2
            if (best is not None and abs(reach - 0.82) >= best[0]) or not stands_high(top[None]) or top[0] < -19.77 or abs(top[2]) > 14.75:
                continue
            if reach > 1 and not clear(line(cap, top), own):
                continue
            lean = min(0.09 * top[1], 0.5) if 0.5 < reach < 1 else 0
            for dx in np.arange(-1.2, 1.21, 0.2):
                for dz in np.arange(-1.2, 1.21, 0.2):
                    far = math.hypot(dx, dz)
                    cost = far + abs(reach - 0.82)
                    if far > min(1.7, 0.2 + top[1] * 0.25) or (best is not None and cost >= best[0]):
                        continue
                    foot = np.array([top[0] + dx, 0, top[2] + dz]) + out * lean
                    points = line(top, foot)
                    if stands(points) and clear(points, own):
                        best = (cost, foot, top, reach)
    return best and best[1:]


# --- Bents

def timber():
    """Everything between the rails and the ground, sorted into a few pieces that are drawn on their own."""
    pieces, bents, bare_spans = {}, [], 0
    count = round(track.length / SPAN)
    hold = lambda i: pieces.setdefault("abcde"[min(4, int((track.at[i][2] + 15) / 6))], [])
    for k in range(count):
        i = round(k * track.n / count) % track.n
        at, right, up = track.at[i], track.right[i], track.up[i]
        cap = at - up * 0.44
        out = np.array([right[0], 0, right[2]]) / math.hypot(right[0], right[2])
        parts = hold(i)
        if at[1] < 1.15: # Low track lies on blocks.
            for side in (-0.55, 0.55):
                p = at + right * side
                if p[1] - 0.32 > 0.1:
                    parts.append(member([p[0], 0, p[2]], p - up * 0.33, 0.24, 0.16, BARE, right))
            bents.append((i, None, None))
            continue
        parts.append(member(cap - right * 0.95, cap + right * 0.95, 0.1, 0.22, FLAT, track.along[i]))
        feet = []
        for side in (-1, 1):
            found = leg(cap, right * side, out * side, i)
            feet.append(found and found[:2])
            if found is None:
                bare_spans += 1
                continue
            foot, top, reach = found
            if reach > 1: # A header under the cap, and a strut back to it
                level = np.array([cap[0], top[1], cap[2]])
                way = (top - level) / np.linalg.norm(top - level)
                parts.append(member(level - way * 0.35, top + way * 0.1, 0.12, 0.26, FLAT, np.cross(way, [0, 1, 0])))
                if reach > 1.5:
                    knee = foot + (top - foot) * max(0, 1 - 0.8 / top[1])
                    parts.append(member(knee, top - way * 0.8, 0.09, 0.12, PAINT, np.cross(way, [0, 1, 0])))
            odd = dice.random()
            aside = np.array([1.0, 0, 1.0]) * (side * 0.0012 + (k % 2) * 0.0035) # Legs that stand together must not share a plane.
            parts.append(member(foot + aside, top + aside, 0.15, 0.15, BARE if odd < 0.07 else PAINT, out))
            f = foot - MID
            parts.append(b(0.34, 0.16, 0.34, f[0], 0, f[2], BARE))
            x, y, z = (foot + (top - foot) * min(1, 1.1 / top[1])) - MID
            parts.append(hit(0.18, min(2.2, top[1] - 0.25), 0.18, x, 0, z)) # Upright, as the player is.
        if None not in feet: # Braced across, between the two legs
            (fa, ta), (fc, tc) = feet
            brace(parts, fa, ta, fc, tc, track.along[i], i, cross=True)
        bents.append((i, *feet))
    for (i, a, c), (j, a2, c2) in zip(bents, bents[1:] + bents[:1]): # And along the track
        for p, q in ((a, a2), (c, c2)):
            if p and q and np.linalg.norm(p[0] - q[0]) < 4:
                brace(hold(i), *p, *q, track.right[i], i, cross=False)
    print(f"coaster: {track.length:.0f} m, {track.seconds:.0f} s, {len(bents)} bents, {bare_spans} legs missing, {sum(map(len, pieces.values()))} timbers")
    return pieces


LEVELS = (0.35, 2.75, 5.2, 7.65, 10.1, 12.5)


def brace(parts, fa, ta, fc, tc, flat, own, cross):
    """Girts and crossed boards between two legs. None where people walk."""
    top = min(ta[1], tc[1]) - 0.35
    on_ = lambda f, t, y: f + (t - f) * ((y - f[1]) / (t[1] - f[1]))
    levels = [y for y in LEVELS if y < top - 0.7] + [top]
    if top < 1.0:
        return
    def nail(p, q, deep, material, proud=0.0): # `proud` keeps crossing boards out of one plane.
        points = line(p, q)
        walks = (points[:, 1] < 2.5) & ~fenced(points)
        if not walks.any() and clear(points, own) and stands_high(points):
            face = np.array([flat[0], 0, flat[2]]) / math.hypot(flat[0], flat[2]) * proud
            parts.append(member(p + face, q + face, 0.05, deep, material, flat, stretch=0.24))
    for n, y in enumerate(levels):
        odd = dice.random()
        if n and odd > 0.03:
            nail(on_(fa, ta, y), on_(fc, tc, y), 0.16, BARE if odd < 0.09 else FLAT)
        if n:
            lo = levels[n - 1]
            ways = [((fa, ta), (fc, tc)), ((fc, tc), (fa, ta))]
            for proud, ((f1, t1), (f2, t2)) in zip((0.002, -0.002), ways if cross else ways[(own // 9 + n) % 2:][:1]):
                nail(on_(f1, t1, lo), on_(f2, t2, y), 0.12, BARE if dice.random() < 0.08 else PAINT, proud)


def stands_high(points):
    x, y, z = points.T
    return not (((x > STRIKER[0] - 0.05) & (z > STRIKER[1] - 0.05) & (y < STRIKER[4])) | (x > -10.41)).any()


def fenced(points):
    """True where the player never goes: between the fences."""
    x, z = points[:, 0], points[:, 2]
    near = np.hypot(track.at[None, FENCED[0]:, 0] - x[:, None], track.at[None, FENCED[0]:, 2] - z[:, None]).min(1) < 1.25
    return near | ((x < -12.7) & (z > 5.05))


# --- Fences

FENCED = (int(np.argmax((np.arange(track.n) > 540) & (track.at[:, 1] < 2.45))), track.n)


def beside(i, off):
    r = track.right[i] * [1, 0, 1]
    p = track.at[i] + r / np.linalg.norm(r) * off
    return [min(p[0], -10.42), 0, p[2]]


def pickets(points, y=0.0, color=RUSTY["teal"], gates=()):
    """The pier's low fence, bent along a path of [x, y, z]."""
    parts = []
    for a, c in zip(points, points[1:]):
        a, c = np.array([a[0], y, a[2]], float), np.array([c[0], y, c[2]], float)
        length = np.linalg.norm(c - a)
        side = np.cross((c - a) / length, [0, 1, 0])
        at = lambda t, h: a + (c - a) * t + [0, h, 0]
        parts += [member(at(0, 0.98), at(1, 0.98), 0.05, 0.06, color, side), member(at(0, 0.15), at(1, 0.15), 0.05, 0.05, color, side)]
        m = at(0.5, 0) - MID
        parts.append({**hit(0.06, 1.05, length, *m), "turn": [0, rn(math.degrees(math.atan2(c[0] - a[0], c[2] - a[2]))), 0]})
        n = max(1, round(length / 0.17))
        for i in range(n):
            if dice.random() > 0.025: # A picket is missing here and there.
                p = at((i + 0.5) / n, 0.17) - MID
                parts.append(b(0.026, 0.8, 0.026, *p, color))
        p = a - MID
        parts += [b(0.08, 1.08, 0.08, *p, CREAM), sph(0.11, 0.11, 0.11, p[0], p[1] + 1.08, p[2], GOLD, sides=8)]
    p = np.array([points[-1][0], y, points[-1][2]]) - MID
    return parts + [b(0.08, 1.08, 0.08, *p, CREAM), sph(0.11, 0.11, 0.11, p[0], p[1] + 1.08, p[2], GOLD, sides=8)]


def fences():
    i0 = FENCED[0]
    ends = range(i0, track.n - round(9.8 / track.step), 7)
    east = [beside(i, -1.32) for i in ends] + [[PLATFORM[0] + 0.1, 0, -1.6], [PLATFORM[0] + 0.1, 0, PLATFORM[1]]]
    west = [beside(i, 1.32) for i in ends] + [[HOME - 1.3, 0, z] for z in (-0.6, 1.3, 3.2, 5.0)]
    return {
        "track": [*pickets(east), *pickets(west), *pickets([east[0], west[0]])],
        "south": [*pickets([[-19.8, 0, 5.0], [-18.3, 0, 5.0], [-16.8, 0, 5.0], west[-1]]), *pickets([[PLATFORM[0] + 0.08, 0, z] for z in (PLATFORM[3] + 0.16, 10.6, 12.7, 14.8)])],
        "deck": pickets([[PLATFORM[2] + 0.05, 0, z] for z in (0.8, 2.75, 4.7, 6.65, 8.6)], DECK) +
                pickets([[-11.5, 0, z] for z in (1.5, 3.0, 4.5)], DECK, RUSTY["coral"]) +
                [q for a, c in ((0.85, GATES[1] - 0.5), (GATES[1] + 0.5, GATES[0] - 0.5), (GATES[0] + 0.5, 8.6)) for q in pickets([[PLATFORM[0] + 0.08, 0, a], [PLATFORM[0] + 0.08, 0, c]], DECK)],
    }


def platform():
    w, n, e, s_ = PLATFORM
    x, z, width, long = (w + e) / 2 - MID[0], (n + s_) / 2, e - w, s_ - n
    out = [s(width, 0.05, long, x, DECK - 0.05, z, "pier_boards"), s(width - 0.08, DECK - 0.05, long - 0.08, x, 0, z, WALL["teal"]),
           b(width + 0.04, 0.07, 0.04, x, DECK - 0.09, n, CREAM), b(0.04, 0.07, long, w - MID[0], DECK - 0.09, z, "#c9a05a r0.8")]
    out += [b(0.03, 0.66, 0.56, -10.33 - MID[0], 1.12, 2.6, WALL["coral"]), *[b(0.05, 1.7, 0.05, -10.36 - MID[0], 0, 2.6 + side, CREAM) for side in (-0.2, 0.2)]]
    # A ramp up from the north and steps down to the south
    rx, rw, run = -11.52 - MID[0], 1.7, 3.3
    tilt = math.degrees(math.atan2(DECK, run))
    out += [b(rw, 0.05, run + 0.06, rx, DECK / 2 - 0.05, n - run / 2, "pier_boards", turn=[-tilt, 0, 0], solid=True)]
    for side in (-1, 1):
        out.append(prism([[0, 0], [run, 0], [run, DECK - 0.03]], 0.05, rx + side * rw / 2, 0, n - run, WALL["teal"], turn=None) | {"turn": [0, -90, 0]})
    for i in range(12): # Cleats, for wet shoes
        t = (i + 0.7) / 12.4
        out.append(b(rw - 0.2, 0.015, 0.035, rx, DECK * t + 0.002, n - run + run * t, "#6b5c4c r0.95", turn=[-tilt, 0, 0]))
    for i in range(2):
        h = DECK * (2 - i) / 3
        out += [b(rw, 0.04, 0.32, rx, h - 0.04, s_ + 0.15 + 0.3 * i, "pier_boards"), b(rw - 0.06, h - 0.04, 0.26, rx, 0, s_ + 0.15 + 0.3 * i, WALL["teal"])]
    out.append(b(rw, 0.04, 1.06, rx, DECK / 2 - 0.04, s_ + 0.45, "none", turn=[31, 0, 0], solid=True))
    for side in (-1, 1): # Handrails on both
        px = rx + side * (rw / 2 - 0.03)
        a, c = [px + MID[0], 0.95, n - run + 0.1], [px + MID[0], DECK + 0.98, n]
        out += [member(a, c, 0.05, 0.05, RUSTY["coral"]), member([a[0], 0.5, a[2]], [c[0], DECK + 0.5, n], 0.04, 0.04, RUSTY["coral"])]
        out += [b(0.06, 0.96, 0.06, px, DECK * t, n - run + 0.1 + (run - 0.1) * t, CREAM) for t in (0, 0.5)]
        out.append({**hit(0.05, 1.0, run, px, DECK / 2, n - run / 2), "turn": [-tilt, 0, 0]})
        out += [member([px + MID[0], DECK + 0.98, s_], [px + MID[0], 0.95, s_ + 0.85], 0.05, 0.05, RUSTY["coral"]), b(0.06, 0.96, 0.06, px, 0, s_ + 0.82, CREAM)]
    return out


def catwalk():
    """Steps up beside the lift, for whoever oils the chain."""
    out, i0, i1 = [], track.lift[0] + 8, track.lift[1] - round(2 * SPACING / track.step) - 4
    x0, x1 = WEST + 0.78, WEST + 1.24
    a = track.at[i0]
    n = 0
    for i in range(i0, i1):
        p = track.at[i]
        if i % 2 == 0:
            odd = dice.random()
            if odd > 0.03:
                out.append(b(x1 - x0, 0.035, 0.24, (x0 + x1) / 2 - MID[0], p[1] - 0.17, p[2], "pier_boards"))
        if (i - i0) % 8 == 0:
            out.append(b(0.06, 1.15, 0.06, x1 - MID[0], p[1] - 0.3, p[2], PAINT))
            q = track.at[min(i + 8, i1)]
            if q[2] < p[2] - 0.3:
                for h, w in ((0.82, 0.07), (0.38, 0.05)):
                    out.append(member([x1, p[1] + h, p[2]], [x1, q[1] + h, q[2]], 0.05, w, RUSTY["coral"], stretch=0.03))
                out.append(member([x1 - 0.03, p[1] - 0.25, p[2]], [x1 - 0.03, q[1] - 0.25, q[2]], 0.05, 0.14, FLAT, stretch=0.03))
    return out


def billboard():
    """The frame that holds the ride's name up over the lift."""
    out = []
    for z in (-3.9, -1.9, 0.1, 2.1):
        i = track.lift[0] + int(np.argmin(abs(track.at[track.lift[0]:track.lift[1], 2] - z)))
        y = track.at[i][1]
        out += [member([WEST + 1.32, y - 0.6, z], [WEST + 1.32, 11.9, z], 0.09, 0.09, PAINT), member([WEST + 1.32, y + 1.5, z], [WEST + 1.32, 11.4, z - 1.6], 0.04, 0.09, BARE)]
    for y in (10.55, 11.75):
        out.append(member([WEST + 1.27, y, -4.4], [WEST + 1.27, y, 2.6], 0.05, 0.12, FLAT))
    return out


# --- The train

LEATHER = "#5c2a25 r0.7"
SEATROWS = (-0.24, 0.62)


def car(first, last):
    """One car, on top of the rails and facing -Z. The bars that hold people in are made by the script."""
    side = [[-0.92, 0.2], [0.9, 0.2], [0.94, 0.5], [0.72, 0.72], [0.45, 0.6], [0.12, 0.56], [-0.02, 0.86], [-0.14, 0.9], [-0.3, 0.6], [-0.74, 0.56], [-0.86, 0.9], [-0.95, 0.88]]
    out = [prism(side, 0.05, x, 0, 0, CAR["teal"], turn=[0, 90, 0]) for x in (-0.56, 0.56)]
    out += [prism([[z * 0.985, y + 0.012] for z, y in side], 0.02, x, 0, 0, CAR["cream"], turn=[0, 90, 0]) for x in (-0.5475, 0.5475)] # Its inner face stays inside the teal, or the two flicker.
    out += [b(1.12, 0.05, 1.84, 0, 0.2, 0, DARK), b(1.07, 0.42, 0.05, 0, 0.24, -0.9, CAR["teal"])]
    for z in SEATROWS:
        out += [b(1.04, 0.12, 0.44, 0, 0.42, z, LEATHER, r=0.045), b(1.04, 0.5, 0.11, 0, 0.5, z + 0.25, LEATHER, r=0.045, turn=[9, 0, 0]), b(1.04, 0.2, 0.36, 0, 0.23, z + 0.02, DARK),
                b(1.1, 0.05, 0.06, 0, 0.98, z + 0.3, CAR["cream"], r=0.02), b(0.02, 0.1, 0.4, 0, 0.5, z, "#3f1c19 r0.8")]
    if first: # A blunt nose with a face on it
        nose = [[0.88, 0.2], [1.02, 0.2], [1.06, 0.25], [1.06, 0.66], [1.0, 0.76], [0.74, 0.79], [0.74, 0.6]]
        out += [prism(nose, 1.14, 0, 0, 0, CAR["teal"], turn=[0, 90, 0]), tube([[-0.57, 0.02, 0], [0.57, 0.02, 0]], 0.025, GOLD, 0, 0.76, -0.98),
                b(1.16, 0.06, 0.1, 0, 0.17, -1.06, IRON, r=0.02)]
        for x in (-0.45, 0.45):
            out += [cyl(0.1, 0.07, x, 0.77, -0.97, GOLD, turn=[90, 0, 0]), sph(0.08, 0.08, 0.05, x, 0.765, -1.01, "#ffe2a8 g1.6", sides=10)]
    if last:
        for x in (-0.4, 0.4):
            out.append(sph(0.09, 0.09, 0.06, x, 0.5, 0.96, "#c43a24 g1.2", sides=8))
        out.append(b(0.9, 0.34, 0.03, 0, 0.3, 0.93, CAR["cream"]))
    else:
        out.append(b(0.08, 0.06, 0.4, 0, 0.16, 1.02, IRON)) # Drawbar
    for z in (-0.62, 0.62):
        out.append(b(1.1, 0.06, 0.08, 0, 0.1, z, IRON))
        for x in (-0.45, 0.45):
            out += [cyl(0.24, 0.07, x, 0.085, z, IRON, turn=[0, 0, 90]), cyl(0.1, 0.09, x, 0.075, z, GOLD, turn=[0, 0, 90]),
                    b(0.05, 0.36, 0.14, x * 1.28, -0.16, z, IRON), cyl(0.12, 0.05, x * 1.12, -0.12, z, IRON, turn=[0, 0, 90])]
    return prop([{**q, "solid": False} for q in out], merge=True)


def lever_box():
    """The operator's post. Two iron levers stand in it, made by the script. Faces +Z."""
    return prop([s(0.62, 0.86, 0.4, 0, 0, 0, WALL["coral"]), b(0.68, 0.05, 0.46, 0, 0.86, 0, WOOD, r=0.015), b(0.54, 0.28, 0.02, 0, 0.5, 0.205, CREAM),
                 b(0.05, 0.02, 0.3, -0.17, 0.905, 0, DARK), b(0.05, 0.02, 0.3, 0.17, 0.905, 0, DARK), b(0.66, 0.08, 0.02, 0, 0.02, 0.205, CREAM), b(0.2, 0.025, 0.26, 0.43, 0.84, 0, WOOD), b(0.025, 0.2, 0.2, 0.34, 0.65, 0, IRON)], script="pier/coaster_levers", merge=True)


def photo_booth():
    """The machine that took your picture on the way down. Faces +Z."""
    return prop([s(0.78, 1.95, 0.55, 0, 0, 0, WALL["teal"]), b(0.84, 0.06, 0.61, 0, 1.95, 0, GOLD), b(0.84, 0.1, 0.61, 0, 0, 0, DARK),
                 b(0.66, 0.5, 0.03, 0, 1.15, 0.275, GOLD, r=0.01), b(0.6, 0.44, 0.02, 0, 1.18, 0.285, DARK),
                 b(0.3, 0.1, 0.03, 0, 0.78, 0.275, GOLD, r=0.01), b(0.24, 0.05, 0.03, 0, 0.805, 0.285, DARK), cyl(0.07, 0.05, 0.25, 0.8, 0.29, CORAL, turn=[90, 0, 0]),
                 b(0.7, 0.2, 0.03, 0, 1.7, 0.275, CREAM), *bulbs(-0.33, 0.33, 1.93, 0.29, 0.11)], script="pier/coaster_photo", merge=True)


def chart_board():
    return prop([s(0.68, 1.9, 0.05, 0, 0, -0.03, WALL["cream"]), b(0.72, 0.05, 0.08, 0, 1.9, -0.03, GOLD), s(0.5, 0.05, 0.4, 0, 0, 0, WOOD),
                 *[b(0.05, 1.3, 0.05, x, 0, -0.16, WOOD, turn=[8, 0, 0]) for x in (-0.25, 0.25)]], script="pier/coaster_chart", merge=True)


WALK = fences()
PROPS = {
    **{f"pier_coaster_timber_{k}": prop(parts, merge=True) for k, parts in timber().items()},
    "pier_coaster_catwalk": prop(catwalk() + billboard(), merge=True),
    "pier_coaster_fence_track": prop(WALK["track"], merge=True),
    "pier_coaster_fence_south": prop(WALK["south"], merge=True),
    "pier_coaster_platform": prop(platform() + WALK["deck"], merge=True),
    "pier_coaster_car_a": car(True, False), "pier_coaster_car_b": car(False, False), "pier_coaster_car_c": car(False, True),
    "pier_coaster_ride": prop([], script="pier/coaster_ride"),
    "pier_coaster_levers": lever_box(), "pier_coaster_photo": photo_booth(), "pier_coaster_chart": chart_board(),
    # A workman's oil can, a grease tin and a folded coat, left on a crate.
    "pier_coaster_crate": prop([s(0.5, 0.36, 0.36, 0, 0, 0, "#8a7a5e r0.95"), *[b(0.52, 0.09, 0.02, 0, 0.03 + 0.115 * i, z, "#a08c69 r0.95") for i in range(3) for z in (-0.18, 0.18)],
                                lathe([[0.055, 0], [0.055, 0.07], [0.02, 0.11], [0.008, 0.13], [0.004, 0.24]], -0.14, 0.36, 0.02, "#7a4a2a r0.5 m0.6", sides=14),
                                cyl(0.12, 0.1, 0.14, 0.36, -0.06, "#33506a r0.6 m0.3"), cyl(0.1, 0.004, 0.14, 0.46, -0.06, "#1a1512 r0.25")], merge=True),
}


def write_line():
    """The line of the track for the game: x, y and z from MID, and the way up."""
    at, up = track.at - MID, track.up
    say = lambda v: ",".join(f"{q:.4f}".rstrip("0").rstrip(".") for q in v)
    first = lambda test: int(np.argmax(test))
    shot = first((np.arange(track.n) > track.lift[1]) & (track.at[:, 2] > -4.0) & (track.at[:, 0] > EAST - 0.1))
    head = {"length": round(track.length, 4), "cars": CARS, "spacing": SPACING, "lift": track.lift, "brake": track.brake, "trim": track.trim, "photo": shot, **BRAKES}
    rows = ",\n".join("    [" + say(np.concatenate([a, u])) + "]" for a, u in zip(at, up))
    path = R / "data/amusement_park/coaster.json"
    path.parent.mkdir(exist_ok=True)
    path.write_text("{\n" + "".join(f"  {json.dumps(k)}: {json.dumps(v)},\n" for k, v in head.items()) + '  "line": [\n' + rows + "\n  ]\n}\n")


def place():
    write_line()
    whole = [P(f"coaster_{k.removeprefix('pier_coaster_')}", k, *(MID[[0, 2]] + (0.002 if k.endswith("fence_south") else 0)), 0, 0) for k in PROPS if any(w in k for w in ("timber", "catwalk", "fence", "platform", "ride"))]
    props = whole + [
        P("coaster_levers", "pier_coaster_levers", -10.75, 5.0, -90, DECK),
        P("coaster_photo", "pier_coaster_photo", -12.2, 9.95, 90),
        P("coaster_chart", "pier_coaster_chart", -10.72, -3.2, 180),
        P("coaster_crate", "pier_coaster_crate", -16.2, -1.2, 24),
P("coaster_rules", "document", -10.3, 2.6, 90, 1.45, text="pier_coaster/rules", standing=True, fixed=True),
        P("coaster_note_levers", "document", -10.75, 5.435, -90, DECK + 0.867, text="pier_coaster/oil"),
        P("coaster_note_crate", "document", -16.03, -1.27, 40, 0.375, text="pier_coaster/timber"),
        sign("coaster_sign", -10.62, 4.2, 90, 2.85, "THE NOR'EASTER", 4.6, 0.72, board="pier_wall_navy", chase=5.0, both_sides=True),
        sign("coaster_name", WEST + 1.36, -0.9, 90, 10.35, "NOR'EASTER", 6.6, 1.5, small="HOLD YOUR HAT", chase=4.0),
        sign("coaster_ticket_sign", -10.62, -1.35, 90, 2.2, "UP THE RAMP", 1.3, 0.34, small="NO TICKET NEEDED", bulbs=False),
    ]
    lights = [Lt("coaster_station", -11.6, 2.2, 3.1, (0.2, 0.2), 1.3, 6.5, WARM, panel=False, rep=(1, 2, 0, 5.2)),
              Lt("coaster_under", -15.9, -9.4, 3.2, (0.2, 0.2), 0.7, 6, WARM, panel=False), Lt("coaster_lane", -17.0, 1.5, 3.0, (0.2, 0.2), 0.6, 6, WARM, panel=False),
              Lt("coaster_ramp", -11.2, -5.2, 3.2, (0.2, 0.2), 0.9, 5, WARM, panel=False), Lt("coaster_turn", -16.0, 12.0, 4.6, (0.2, 0.2), 0.8, 7, WARM, panel=False)]
    lights += on(1, Lt("coaster_mid", -14.8, -10.6, 2.4, (0.2, 0.2), 0.8, 8, WARM, panel=False))
    lights += on(2, Lt("coaster_high", -15.1, 8.0, 0.4, (0.2, 0.2), 0.8, 8, WARM, panel=False), Lt("coaster_board", -15.6, -0.9, 3.0, (0.2, 0.2), 1.1, 7, WARM, panel=False))
    lights += on(3, Lt("coaster_crest", -15.1, -10.6, 3.6, (0.2, 0.2), 1.0, 9, WARM, panel=False))
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "walk", "level": 35, "at": [-8.8, 1.67, 11.0], "yaw": 40, "pitch": 14},
    {"name": "station", "level": 35, "at": [-10.0, 1.67, -6.2], "yaw": 200, "pitch": 6},
    {"name": "platform", "level": 35, "at": [-11.1, 2.2, 1.3], "yaw": 150, "pitch": -4},
    {"name": "under", "level": 35, "at": [-13.2, 1.67, -11.2], "yaw": 150, "pitch": 14},
    {"name": "gallery", "level": 37, "at": [-7.0, 1.67, 9.5], "yaw": 60, "pitch": -6},
    {"name": "top", "level": 38, "at": [-9.8, 1.67, 3.0], "yaw": 50, "pitch": -12},
    {"name": "ride", "level": 35, "at": [-11.6, 1.67, 7.7], "yaw": 180, "pitch": 0, "station": "Generated/Props/CoasterRide/FrontSeat", "use": True},
]
