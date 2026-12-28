#!/usr/bin/env python3
"""Builds the boiler hall of the new Inferno's B16: the boilers, the wood of pipes, the ceiling, the walls and the channel.

  python3 tools/inferno_models/b16_boilers.py [NAME...]      Writes art/models/inferno_b16/<part>.glb

Places are the level's own, in meters. The wood grows by chance from a fixed seed: every trunk is a pipe that stands on
a flange, forks through Y pieces and ends in the ceiling. b16_plan.py says where the trunks, rails and bridges are. Needs shapely and mapbox_earcut.
"""
import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "cathedral")]
from mesh import *

sys.path.insert(0, str(HERE))
from b16_plan import *

FOLDER = "inferno_b16"
IRON, BRICK, STEEL, BARK, PEEL, BRASS, VALVE, WALL, GRATE = "inferno_b16_iron", "basement_brick", "inferno_b16_steel", "inferno_b16_bark", "inferno_b16_peel", "hotel_brass", "inferno_b16_valve", "inferno_b16_wall", "inferno_b16_grate"
dice = np.random.default_rng(16)


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v) + 1e-12)


def facing(way):
    """A basis whose y runs along `way`."""
    y = unit(way)
    x = unit(np.cross(y, (0, 0, 1) if abs(y[2]) < .9 else (1, 0, 0)))
    return np.stack([x, y, np.cross(x, y)], 1)


def rounded(path, bend):
    """Cuts the corners of a path with arcs, as elbows do."""
    p = [np.asarray(q, float) for q in path]
    out = [p[0]]
    for a, q, c in zip(p, p[1:], p[2:]):
        r = min(bend, np.linalg.norm(q - a) * .48, np.linalg.norm(c - q) * .48)
        start, end = q + unit(a - q) * r, q + unit(c - q) * r
        for t in np.linspace(0, 1, 5 if r > .3 else 4):
            out.append((1 - t) ** 2 * start + 2 * t * (1 - t) * q + t * t * end)
    out.append(p[-1])
    return np.array(out)


def fine(path, step):
    """More points along it."""
    out = [path[0]]
    for a, c in zip(path, path[1:]):
        n = max(1, int(np.ceil(np.linalg.norm(c - a) / step)))
        out += [a + (c - a) * i / n for i in range(1, n + 1)]
    return np.array(out)


def pipe(m, path, r, sides=12, bend=None, material=BARK, rough=.0, end=None, seed=0.0):
    """A lagged pipe. Its pattern is laid along it in meters, and `rough` swells it as bark does."""
    p = fine(rounded(path, bend or r * 3.2), .48 if r > .12 else .7)
    keep = np.concatenate([[True], np.linalg.norm(np.diff(p, axis=0), axis=1) > 1e-4])
    p = p[keep]
    along = np.gradient(p, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    across = unit(np.cross(along[0], (0, 1, 0) if abs(along[0][1]) < .9 else (1, 0, 0)))
    a = np.linspace(0, 2 * math.pi, sides + 1)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    size = np.linspace(r, end or r, len(p))
    rows, uv = [], []
    turns = max(1, round(2 * math.pi * r / .55)) # Whole times round, so that there is no seam.
    for i in range(len(p)):
        across = unit(across - along[i] * (across @ along[i]))
        up = np.cross(across, along[i])
        s = far[i]
        swell = 1 + rough * (np.sin(a * 3 + s * 1.7 + seed) * .5 + np.sin(a * 5 - s * 2.9 + seed * 2) * .35 + .5 * np.sin(s * 4.1 + seed))
        rows.append(p[i] + (np.cos(a)[:, None] * across + np.sin(a)[:, None] * up) * (size[i] * swell)[:, None])
        uv += [(q / (2 * math.pi) * turns, s / .9) for q in a]
    m.grid(rows, material, uv=uv)
    return p, along


def flange(m, at, way, r, bolts=8, thick=.045):
    """Two plates bolted together round a pipe."""
    basis = facing(way)
    for y in (-thick, .004):
        m.lathe([[r, y], [r * 1.5, y], [r * 1.5, y + thick - .004], [r, y + thick - .004]], at, STEEL, 10, basis=basis)
    for i in range(bolts):
        q = 2 * math.pi * i / bolts
        m.lathe([[.017, -.025 - thick], [.015, thick + .025]], np.asarray(at) + basis @ (r * 1.3 * math.cos(q), 0, r * 1.3 * math.sin(q)), STEEL, 4, basis=basis)


def band(m, at, way, r):
    m.lathe([[r, -.022], [r * 1.05 + .004, -.02], [r * 1.05 + .004, .02], [r, .022]], at, STEEL, 12, basis=facing(way))


def valve(m, at, way, r, out):
    """A globe valve with a handwheel that stands out to `out`."""
    basis = facing(way)
    m.lathe([[r * 1.05, -r * 1.7], [r * 1.5, -r * 1.65], [r * 1.5, -r * 1.35], [r * 1.1, -r * 1.2], [r * 1.42, -r * .6], [r * 1.5, 0], [r * 1.42, r * .6], [r * 1.1, r * 1.2], [r * 1.5, r * 1.35], [r * 1.5, r * 1.65], [r * 1.05, r * 1.7]], at, STEEL, 10, basis=basis)
    o = unit(np.asarray(out) - unit(way) * (np.asarray(out) @ unit(way)))
    spin = facing(o)
    at = np.asarray(at, float)
    m.lathe([[r * .75, r * .8], [r * .75, r * 1.7], [r * .95, r * 1.72], [r * .95, r * 1.95], [.022, r * 2.0], [.018, r * 3.4]], at, STEEL, 10, basis=spin)
    wheel, hub = max(r * 1.25, .1), at + o * r * 3.3
    ring = [hub + spin @ (wheel * math.cos(q), 0, wheel * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 14)]
    m.tube(ring, .014, VALVE, 4, caps=False)
    for i in range(3):
        q = spin @ (math.cos(i * math.pi / 3), 0, math.sin(i * math.pi / 3)) * wheel
        m.tube([hub - q, hub + q], .008, VALVE, 5)
    m.lathe([[.0, -.02], [.032, -.018], [.032, .018], [0, .02]], hub, VALVE, 8, basis=spin)


def hanger(m, at, r):
    """A strap round a pipe on a rod from the ceiling."""
    x, y, z = at
    if y + r < UNDER + .2:
        m.tube([(x, y + r, z), (x, TOP - .12, z)], .009, STEEL, 5, caps=False)


def peel(m, at, way, r, turned, long):
    """A strip of lagging that has come loose and curls away."""
    basis = facing(way)
    rows, uv = [], []
    wide = dice.uniform(.5, .95)
    for i in range(4):
        s = i / 3
        row = []
        for j in range(4):
            t = j / 3
            q = turned + t * wide
            out = r * 1.05 + .02 + (t ** 2.2) * dice.uniform(.05, .07) * (1.2 + math.sin(s * 3.1)) + .10 * t * (s - .5) ** 2
            row.append(np.asarray(at) + basis @ (out * math.cos(q), (s - .5) * long * (1 - .25 * t), out * math.sin(q)))
            uv.append((q / (2 * math.pi) * 3, s * long / .9))
        rows.append(row)
    m.grid(rows, PEEL, uv=uv)


def clear_of(x, z, reach=0.0):
    """Where boughs may be: not over the shaft and not in the boilers."""
    over = -6.7 - reach < x < 6.7 + reach and 8.3 - reach < z < 21.7 + reach
    return not over and -17.5 < x < 12.3 + (4.5 if z > 25.2 or z < 1.5 else 0) and -4.5 < z < 28.5 and not (-8.4 < x < 8.4 and z < 1.75)


def grow(m, at, way, r, level, seed):
    """One bough: a pipe to its next fork, and what comes out of that."""
    at, way = np.asarray(at, float), unit(way)
    long = dice.uniform(.75, 1.25) * (1.25 if level > 1 else 1.0)
    for _ in range(12): # Look for a way that stays in the hall.
        end = at + way * long
        if clear_of(end[0], end[2]):
            break
        q = dice.uniform(0, 2 * math.pi)
        way = unit((math.cos(q), max(way[1], .25), math.sin(q)))
    end[1] = min(end[1], 4.02 - r)
    knee = at + (end - at) * .5 + np.array([0, dice.uniform(-.04, .12), 0])
    pipe(m, [at, knee, end], r, 8 if r > .12 else 6 if r > .07 else 5, rough=.045 if r > .09 else 0, seed=seed)
    ahead = unit(end - knee)
    if r > .07:
        flange(m, at + (knee - at) * .32, knee - at, r, 6 if r < .12 else 8)
    else:
        band(m, at + (knee - at) * .4, knee - at, r)
    if dice.random() < .16 and .055 < r < .16:
        side = np.cross(ahead, (0, 1, 0)) * dice.choice([-1, 1]) + (0, -.35, 0)
        valve(m, knee + (end - knee) * .5, ahead, r, side)
    if dice.random() < .6:
        hanger(m, end - ahead * .12, r)
    if r > .09 and dice.random() < .6:
        peel(m, at + (knee - at) * .75, knee - at, r, dice.uniform(0, 6), dice.uniform(.25, .5))
    if level <= 0 or r < .06 or end[1] > 3.95:
        rise(m, end, ahead, r)
        return
    # The fork: a collar, and two or three boughs that part from it.
    m.ball(r * 1.16, end, BARK, 8)
    count = 3 if level > 1 and dice.random() < .3 else 2
    first = dice.uniform(0, 2 * math.pi)
    flat = np.array([ahead[0], 0, ahead[2]])
    for i in range(count):
        q = first + 2 * math.pi * i / count + dice.uniform(-.5, .5)
        out = np.array([math.cos(q), 0, math.sin(q)])
        child = unit(out * dice.uniform(.6, 1.05) + np.array([0, dice.uniform(.35, .8) * max(0.0, (4.1 - end[1]) / 1.6), 0]) + flat * .45)
        grow(m, end + child * r * .5, child, r * dice.uniform(.60, .76), level - 1, seed + i * 2.3 + 1)


def rise(m, at, ahead, r):
    """The end of a bough: an elbow up, and a plate where it goes into the ceiling."""
    at = np.asarray(at, float)
    turn_ = at + ahead * max(r * 2.5, .16)
    turn_[1] = at[1]
    if not clear_of(turn_[0], turn_[2]):
        turn_ = at + (0, .01, 0)
    pipe(m, [at, turn_, (turn_[0], TOP, turn_[2])], r, 6 if r > .07 else 4, bend=r * 2.6)
    band(m, (turn_[0], 4.12, turn_[2]), (0, 1, 0), r)


def trunk(m, x, z, r, foot=DECK, forks=2, seed=0.0):
    """A pipe that stands like a tree: roots of smaller pipes at its foot, bark that peels, boughs above."""
    m.lathe([[r * 1.9, 0], [r * 1.9, .05], [r * 1.2, .052]], (x, foot, z), STEEL, 16)
    for i in range(8):
        q = 2 * math.pi * i / 8
        m.lathe([[.022, .05], [.022, .085], [0, .09]], (x + r * 1.6 * math.cos(q), foot, z + r * 1.6 * math.sin(q)), STEEL, 6)
    high = dice.uniform(1.55, 2.35)
    lean = dice.uniform(-.16, .16, 2)
    top = np.array([x + lean[0], foot + high, z + lean[1]])
    p, _ = pipe(m, [(x, foot, z), (x + lean[0] * .2, foot + high * .45, z + lean[1] * .2), top], r, 13, rough=.06, seed=seed, end=r * .94)
    for y in (.32, .5) if r > .2 else (.4,):
        band(m, (x, foot + high * y, z), (0, 1, 0), r * 1.03)
    flange(m, (x + lean[0] * .1, foot + high * .2, z + lean[1] * .1), (0, 1, 0), r, 10)
    for _ in range(3 if r > .18 else 2):
        peel(m, (x + lean[0] * .2, foot + high * dice.uniform(.3, .75), z + lean[1] * .2), (0, 1, 0), r, dice.uniform(0, 6), dice.uniform(.35, .7))
    for i in range(dice.integers(0, 3)): # Roots: thin pipes that come out of the deck and join it.
        q = dice.uniform(0, 2 * math.pi)
        o = np.array([math.cos(q), 0, math.sin(q)])
        thin, far = dice.uniform(.03, .055), r + dice.uniform(.16, .28)
        up = dice.uniform(.5, 1.2)
        pipe(m, [(x + o[0] * far, foot, z + o[2] * far), (x + o[0] * far, foot + up, z + o[2] * far), (x, foot + up + .22, z)], thin, 6)
        flange(m, (x + o[0] * far, foot + .1, z + o[2] * far), (0, 1, 0), thin, 4, .02)
    if dice.random() < .3:
        q = math.atan2(15 - z, -x) + dice.uniform(-.7, .7)
        valve(m, (x + lean[0] * .3, foot + high * .62, z + lean[1] * .3), (0, 1, 0), r, (math.cos(q), 0, math.sin(q)))
    m.ball(r * 1.13, top, BARK, 12)
    count = 3 if r > .2 else 2
    first = dice.uniform(0, 2 * math.pi)
    for i in range(count):
        q = first + 2 * math.pi * i / count + dice.uniform(-.4, .4)
        way = unit((math.cos(q), dice.uniform(.7, 1.25), math.sin(q)))
        grow(m, top + way * r * .5, way, r * dice.uniform(.62, .78), forks, seed + i)


def mains(chunks):
    """The great pipes from the boilers' domes: over the gallery, along the shaft on both sides, and off into the wood."""
    runs = [
        (0, .20, [(15.2, 3.9, 4.2), (15.2, 4.05, 4.2), (13.0, 4.05, 4.2), (10.4, 3.95, 2.9), (3.0, 3.9, 3.0), (-3.0, 3.95, 5.6), (-10.8, 3.8, 5.4)]),
        (1, .26, [(15.2, 3.9, 8.7), (15.2, 4.0, 8.7), (11.4, 4.0, 8.7), (8.3, 3.95, 6.6), (0.0, 3.92, 6.5), (-7.2, 3.9, 6.9), (-11.4, 3.7, 9.2)]),
        (3, .26, [(15.2, 3.9, 17.7), (15.2, 4.0, 17.7), (11.2, 4.0, 17.7), (8.4, 3.95, 23.4), (0.5, 3.92, 23.5), (-7.0, 3.9, 22.9), (-11.3, 3.7, 19.6)]),
        (4, .21, [(15.2, 3.9, 22.2), (15.2, 4.05, 22.2), (12.2, 4.05, 22.2), (9.6, 3.95, 25.4), (2.0, 3.85, 25.2), (-6.0, 3.95, 25.9), (-11.4, 3.8, 24.6)]),
        (2, .23, [(15.2, 3.9, 13.2), (15.2, 4.02, 13.2), (9.9, 4.02, 13.2), (9.7, 3.98, 9.4), (9.2, 3.96, 6.0)]),
        (2, .20, [(9.95, 4.0, 13.4), (9.7, 3.96, 17.0), (9.3, 3.94, 22.3)]),
    ]
    for which, r, path in runs:
        p, along = pipe(chunks(path[0]), path, r, 14, bend=1.1, rough=.035, seed=which)
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        next_, count = 1.5, 0
        for i in range(1, len(p) - 1):
            if far[i] < next_:
                continue
            m = chunks(p[i])
            count += 1
            next_ = far[i] + dice.uniform(1.0, 1.7)
            if count % 3 == 0:
                flange(m, p[i], along[i], r, 10)
            elif count % 3 == 1:
                band(m, p[i], along[i], r * 1.02)
                hanger(m, p[i], r)
                if dice.random() < .7:
                    peel(m, p[i] + along[i] * .3, along[i], r, dice.uniform(3.4, 5.6), .5)
            elif p[i][0] < 11: # A bough that leaves it.
                side = np.cross(along[i], (0, 1, 0)) * dice.choice([-1, 1])
                way = unit(side + along[i] * .8 + (0, dice.uniform(-.25, .05), 0))
                spot = p[i] + way * 1.2
                if clear_of(spot[0], spot[2]):
                    grow(m, p[i] + way * r * .6, way, r * .55, 1, i * .7)
        if path[-1][0] < -9 and which != 2: # Down among the others.
            x, y, z = path[-1]
            m = chunks(path[-1])
            m.ball(r * 1.12, (x, y, z), BARK, 12)
            for q in (.5, 2.4, 4.4):
                way = unit((math.cos(q) - .4, .1, math.sin(q)))
                grow(m, (x, y, z), way, r * .6, 1, q)
            pipe(m, [(x, y, z), (x - .3, y - 1.4, z + .25), (x - .25, DECK, z + .3)], r, 14, rough=.06, seed=which)
            flange(m, (x - .25, DECK + .12, z + .3), (0, 1, 0), r, 10)
        elif len(path) > 3 or True:
            end = p[-1]
            if path[-1][0] > 0:
                rise(chunks(end), end, along[-1], r)


def wood():
    parts = {}
    def chunks(at):
        x, z = at[0], at[2]
        name = "west_north" if x < -8 and z < 9 else "west_middle" if x < -8 and z < 19 else "west_south" if x < -8 else "south" if z > 22 else "north" if x < 8.2 else "east"
        return parts.setdefault(name, Mesh())
    for i, (x, z, r) in enumerate(trunks()):
        on_deck = x < -8.25 and z > 1.3 or z > 23.1 or x < -8.25
        trunk(chunks((x, 0, z)), x, z, r, DECK if on_deck else 0.0, 2 if r > .2 else 1, i * 1.3)
    mains(chunks)
    return parts


def rivets(m, places, way, size=.02):
    basis = facing(way)
    for at in places:
        m.lathe([[size, 0], [size * .8, size * .55], [0, size * .8]], at, IRON, 6, basis=basis)


def boiler():
    """One boiler, its front at z = 0 and facing +z: a riveted drum in a brick setting, with doors left out for the script."""
    m = Mesh()
    r, y, long = 1.86, 2.02, 5.0
    ahead = np.array([[1.0, 0, 0], [0, 0, -1], [0, 1, 0]]) # y runs along +z.
    shell = Mesh().lathe([[r, -long], [r, -.02]], (0, y, 0), IRON, 40, basis=ahead)
    m.placed(shell)
    for z in (-.35, -1.75, -3.15, -4.55):
        m.lathe([[r, z - .1], [r + .022, z - .1], [r + .022, z + .1], [r, z + .1]], (0, y, 0), IRON, 40, basis=ahead)
        for k in (-.06, .06):
            for i in range(18):
                q = math.pi * (i / 17 * 1.16 - .08)
                rivets(m, [(math.cos(q) * (r + .022), y + math.sin(q) * (r + .022), z + k)], (math.cos(q), math.sin(q), 0))
    # The front: a rim, a dished plate and the setting below.
    m.lathe([[r - .02, -.06], [r + .07, -.05], [r + .07, .05], [r - .02, .07], [r - .16, .07], [r - .18, .02]], (0, y, 0), IRON, 40, basis=ahead)
    plate = Point(0, y).buffer(r - .1, 20)
    for x in (-.8, .8):
        plate = plate.difference(rect(x - .38, 1.02, x + .38, 1.62))
    m.slab(plate, .05, IRON, z=0.0)
    rivets(m, [(math.cos(q) * (r - .07), y + math.sin(q) * (r - .07), .07) for q in np.linspace(0, 2 * math.pi, 44, endpoint=False)], (0, 0, 1), .024)
    front = rect(-2.12, 0, 2.12, 1.0).union(rect(-2.12, 0, -1.7, 2.2)).union(rect(1.7, 0, 2.12, 2.2)).difference(Point(0, y).buffer(r + .06, 24))
    m.slab(front, .5, BRICK, z=-.2)
    for s_ in (-1, 1):
        m.box((.5, 2.1, long), (s_ * 1.88, 1.05, -long / 2), BRICK)
        m.box((.52, .06, long + .3), (s_ * 1.88, 2.13, -long / 2 + .1), STEEL)
        m.box((.1, 2.24, .12), (s_ * 2.1, 1.12, .1), STEEL)
    m.box((4.3, .12, .1), (0, .06, .1), STEEL)
    m.box((3.3, .08, .14), (0, .86, .07), STEEL)
    # Frames of the fire doors, and the ash doors with the glow under them.
    for x in (-.8, .8):
        for w, h, a, c in ((.96, .1, 0, .36), (.96, .1, 0, -.36), (.1, .82, -.43, 0), (.1, .82, .43, 0)):
            m.box((w, h, .12), (x + a, 1.32 + c, .06), STEEL)
        m.box((.9, .5, .06), (x, .48, .06), STEEL)
        for i in range(5):
            m.box((.72, .05, .03), (x, .32 + i * .085, .1), IRON)
        for i in range(4):
            m.box((.7, .026, .012), (x, .3625 + i * .085, .096), "inferno_b16_glow")
        m.lathe([[.0, 0], [.05, .0], [.05, .05], [0, .06]], (x, .74, .1), BRASS, 10, basis=ahead)
    m.box((.16, .82, .1), (0, 1.32, .06), STEEL)
    # Doors for sweeping the tubes, and the maker's plate.
    for s_ in (-1, 1):
        half = Point(0, 0).buffer(1.02, 18).intersection(rect(.03, -.02, 2, 2)) if s_ > 0 else Point(0, 0).buffer(1.02, 18).intersection(rect(-2, -.02, -.03, 2))
        m.slab(half, .05, STEEL, z=.05, at=(0, 2.28, 0))
        for y_ in (.24, .62):
            m.box((.6 if y_ < .5 else .42, .055, .04), (s_ * (.62 if y_ < .5 else .5), 2.28 + y_, .095), IRON)
        m.tube([(s_ * .12, 2.5, .08), (s_ * .12, 2.5, .15), (s_ * .12, 2.78, .15), (s_ * .12, 2.78, .08)], .014, BRASS, 6)
    m.box((1.0, .2, .03), (0, 1.94, .06), BRASS)
    m.box((.92, .13, .034), (0, 1.94, .062), IRON)
    # Water glass, try cocks and the steam dome.
    m.tube([(1.3, 2.35, .1), (1.3, 3.1, .1)], .016, "inferno_b16_gauge", 8)
    for y_ in (2.33, 3.1):
        m.box((.07, .07, .16), (1.3, y_, .08), BRASS)
    for x in (1.23, 1.37):
        m.tube([(x, 2.33, .13), (x, 3.1, .13)], .006, BRASS, 5)
    for y_ in (2.45, 2.7, 2.95):
        m.tube([(1.5, y_, .02), (1.5, y_, .14), (1.5, y_ - .09, .16)], .013, BRASS, 6)
        m.box((.08, .014, .014), (1.5, y_ + .03, .12), BRASS)
    m.lathe([[.62, 0], [.62, .06], [.46, .1], [.44, .2], [.36, .28], [.24, .32], [.24, .36]], (0, y + r - .06, -2.3), IRON, 24)
    m.lathe([[.3, 3.86], [.42, 3.88], [.42, 3.93], [.22, 3.94]], (0, 0, -2.3), STEEL, 20)
    # Safety valves, and a feed pipe down the side.
    for x in (-.34, .34):
        m.lathe([[.06, 3.72], [.06, 3.95], [.09, 3.97], [.09, 4.02], [.05, 4.04], [.05, 4.14], [0, 4.16]], (x, 0, -1.0), BRASS, 12)
    pipe(m, [(-1.55, 0, .3), (-1.55, 2.9, .3), (-1.0, 3.35, .1), (-.95, 3.36, -.1)], .05, 8, bend=.2, material=STEEL)
    valve(m, (-1.55, 1.75, .3), (0, 1, 0), .05, (0, 0, 1))
    return m


def door():
    """A fire door, hung on its left edge, 0.84 by 0.68."""
    m = Mesh()
    m.slab(rect(0, -.34, .84, .34), .045, STEEL)
    m.slab(rect(.09, -.25, .75, .25), .03, IRON, z=.036)
    for y in (-.21, .21):
        m.box((.74, .05, .03), (.36, y, .05), IRON)
        m.lathe([[.032, -.06], [.032, .06]], (0, y, .01), STEEL, 10)
    for i in range(3):
        m.box((.3, .02, .006), (.43, -.09 + i * .07, .053), "inferno_b16_glow")
    m.tube([(.74, -.12, .03), (.74, -.12, .1), (.74, .12, .1), (.74, .12, .03)], .014, BRASS, 6)
    rivets(m, [(x, y, .024) for x in (.05, .79) for y in np.linspace(-.29, .29, 5)] + [(x, y, .024) for x in np.linspace(.2, .64, 4) for y in (-.3, .3)], (0, 0, 1), .016)
    return m


def ceiling():
    """Shallow arches of brick between riveted girders. They run west to east, and stop at the shaft."""
    m = Mesh()
    pitch = 2.2
    lines = [-4.9 + pitch * i for i in range(16)]
    spans = lambda z: [(-17.9, 17.9)] if z > 22.3 else [(-17.9, -7.1), (7.1, 17.9)] if z > 7.6 or z < 1.2 else [(-17.9, 17.9)]
    for z in lines:
        for a, c in spans(z):
            for y, w, h in ((UNDER + .012, .24, .024), (TOP - .012, .24, .024), ((UNDER + TOP) / 2, .024, TOP - UNDER)):
                m.box((c - a, h, w), ((a + c) / 2, y, z), STEEL)
            n = int((c - a) / .8)
            for i in range(n):
                x = a + (i + .5) * (c - a) / n
                for k in (-.08, .08):
                    m.lathe([[.018, 0], [0, .014]], (x, UNDER, z + k), STEEL, 4, basis=np.diag([1.0, -1, -1]))
    cuts = sorted({*lines, 1.3, 7.9, 22.1, 28.9})
    for z0, z1 in zip(cuts, cuts[1:]):
        mid, half = (z0 + z1) / 2, pitch / 2
        whole = min(range(len(lines)), key=lambda i: abs(lines[i] + half - mid))
        c0 = lines[whole] + half
        rows = []
        for z in np.linspace(z0, z1, 7):
            k = (z - c0) / half
            rows.append((z, TOP - .3 + .24 * math.sqrt(max(0, 1 - k * k * .97))))
        for a, c in ([(-17.95, 17.95)] if z0 >= 22.05 or (1.25 < mid < 7.9) else [(-17.95, -7.05), (7.05, 17.95)]):
            m.grid([[(x, y, z) for x in (a, c)] for z, y in rows], BRICK, flip=True)
    # A deep plate girder round the shaft.
    for a, c, at, axis in ((7.2, 22.8, 7.28, "z"), (7.2, 22.8, -7.28, "z"), (-7.4, 7.4, 7.72, "x"), (-7.4, 7.4, 22.28, "x")):
        put = lambda u, y, w: (at + w, y, u) if axis == "z" else (u, y, at + w)
        size = lambda long, h, d: (d, h, long) if axis == "z" else (long, h, d)
        m.box(size(c - a, .78, .05), put((a + c) / 2, 4.31, 0), STEEL)
        for y in (3.93, 4.68):
            m.box(size(c - a, .035, .34), put((a + c) / 2, y, 0), STEEL)
        for i in range(8):
            for w in (-.1, .1):
                m.box(size(.04, .74, .15), put(a + (i + .5) * (c - a) / 8, 4.31, w), STEEL)
        places = [put(a + (i + .5) * (c - a) / 44, y, w) for i in range(44) for y in (4.03, 4.58) for w in (-.028, .028)]
        for q in places:
            w = (q[0] - at, 0, 0) if axis == "z" else (0, 0, q[2] - at)
            m.lathe([[.02, 0], [0, .016]], q, STEEL, 5, basis=facing(w))
    return m


def wall_panels():
    """The outer walls: dark tile, brick arches between iron pilasters, a cornice of rivets."""
    m = Mesh()
    def side(lo, hi, at, axis, face, step):
        own = Mesh()
        n = max(1, round((hi - lo) / step))
        wide = (hi - lo) / n
        own.box((hi - lo, .3, .09), ((lo + hi) / 2, .15, .045), "marble_black")
        own.box((hi - lo, .1, .13), ((lo + hi) / 2, 1.5, .065), STEEL)
        own.box((hi - lo, .16, .16), ((lo + hi) / 2, 3.86, .08), STEEL)
        own.box((hi - lo, .05, .2), ((lo + hi) / 2, 3.96, .1), BRASS)
        for i in range(n):
            mid = lo + (i + .5) * wide
            half = wide / 2 - .42
            body = rect(mid - wide / 2, 1.55, mid + wide / 2, 3.8).difference(Polygon([(mid + half, 1.5), *(arch(half, .75, (mid, 2.75), 10)), (mid - half, 1.5)]))
            own.slab(body, .1, WALL, z=.05)
            t = arch(half + .1, .85, (mid, 2.75), 10)
            own.sweep(np.column_stack([t, np.full(len(t), .1)]), [(-.1, -.02), (-.1, .03), (.1, .03), (.1, -.02)], BRICK, up=(0, 0, 1))
            own.box((half * 2, .07, .1), (mid, 1.6, .05), STEEL)
            own.box((half * 2, 2.0, .02), (mid, 2.5, .01), BRICK)
            # A round louver, or a fan of slits, in the head of every arch.
            for r_, d in ((.44, .06), (.38, .09)):
                own.slab(Point(mid, 2.72).buffer(r_, 12).difference(Point(mid, 2.72).buffer(r_ - .06, 12)), d, STEEL, z=d / 2)
            for k in range(-3, 4):
                w = 2 * math.sqrt(max(.01, .34 ** 2 - (k * .1) ** 2))
                own.box((w, .02, .07), (mid, 2.72 + k * .1, .04), IRON, turn(30, 0, 0))
        for i in range(n + 1):
            q = min(max(lo + i * wide, lo + .2), hi - .2)
            for w, d in ((.5, .12), (.3, .2)):
                own.box((w, 3.9, d), (q, 1.95, d / 2), STEEL)
            for y in np.arange(.6, 3.8, .8):
                for x in (-.2, .2):
                    own.lathe([[.02, 0], [0, .014]], (q + x, y, .12), STEEL, 5, basis=facing((0, 0, 1)))
            own.box((.62, .14, .26), (q, 3.84, .13), STEEL)
            own.box((.06, 3.2, .02), (q, 1.9, .21), BRASS)
        basis = np.array([[0, 0, face], [0, 1, 0], [1, 0, 0]], float) if axis == "z" else np.diag([1.0, 1, face])
        m.placed(own, (at, 0, 0) if axis == "z" else (0, 0, at), basis)
    side(-4.9, 28.9, -17.9, "z", 1, 4.2)
    side(-17.9, 17.9, 28.9, "x", -1, 4.5)
    side(-17.9, -8.1, -4.9, "x", 1, 4.9)
    side(8.1, 17.9, -4.9, "x", 1, 4.9)
    side(-4.9, 1.4, 17.9, "z", -1, 3.1)
    side(24.7, 28.9, 17.9, "z", -1, 4.2)
    side(-4.9, 1.3, -8.1, "z", -1, 3.1)
    side(-4.9, 1.3, 8.1, "z", 1, 3.1)
    side(-8.1, -1.5, 1.4, "x", 1, 3.3)
    side(1.5, 8.1, 1.4, "x", 1, 3.3)
    return m


def channel():
    """Iron lips along the red channel, brass rails over them and grated bridges across."""
    m = Mesh()
    def rail(a, c):
        a, c = np.asarray(a, float), np.asarray(c, float)
        long = np.linalg.norm(c - a)
        if long < .3:
            return
        n = max(1, round(long / 1.5))
        for i in range(n + 1):
            x, z = a + (c - a) * i / n
            m.lathe([[.05, 0], [.05, .02], [.022, .05], [.018, .42], [.034, .46], [.034, .5], [.018, .54], [.018, .86], [.036, .92], [.02, .97], [0, .98]], (x, DECK, z), BRASS, 7)
        for y, r in ((.9, .021), (.48, .013)):
            m.tube([(a[0], DECK + y, a[1]), (c[0], DECK + y, c[1])], r, BRASS, 7)
    def lip(a, c):
        a, c = np.asarray(a, float), np.asarray(c, float)
        long, mid = np.linalg.norm(c - a), (a + c) / 2
        w = (long, .24, .1) if abs(a[1] - c[1]) < .01 else (.1, .24, long)
        m.box(w, (mid[0], .07, mid[1]), STEEL)
    for a, c in RAILS:
        rail(a, c)
    for a, c in LIPS:
        lip(a, c)
    def bridge(x, z, along, long=1.5, wide=1.3):
        own = Mesh()
        for i in range(int(long / .05)):
            own.box((wide, .03, .014), (0, DECK + .02, -long / 2 + (i + .5) * .05), GRATE)
        for q in (-wide / 2, 0, wide / 2):
            own.box((.035, .07, long), (q, DECK + .005, 0), STEEL)
        for s_ in (-1, 1):
            own.tube([(s_ * (wide / 2), DECK, -long / 2 - .05), (s_ * (wide / 2), DECK + .92, -long / 2 - .05), (s_ * (wide / 2), DECK + .92, long / 2 + .05), (s_ * (wide / 2), DECK, long / 2 + .05)], .02, BRASS, 8)
            own.tube([(s_ * (wide / 2), DECK + .48, -long / 2), (s_ * (wide / 2), DECK + .48, long / 2)], .012, BRASS, 6)
        m.placed(own, (x, 0, z), turn(0, 90, 0) if along == "x" else None)
    for z in BRIDGES_W:
        bridge(-12.9, z, "x")
    for x in BRIDGES_S:
        bridge(x, 27.2, "z")
    # The wide one on the way: no rails across it, and its own rails along the sides.
    for i in range(72):
        m.box((1.2, .03, .014), (-2.1, DECK + .02, 23.12 + i * .05), GRATE)
    for x in (-2.66, -2.1, -1.54):
        m.box((.04, .07, 3.6), (x, DECK + .005, 24.9), STEEL)
    # Where it begins: a spout from the last boiler's setting.
    m.box((.5, 1.0, 1.7), (15.45, .5, 27.2), BRICK)
    m.box((.56, .1, 1.76), (15.45, 1.03, 27.2), STEEL)
    m.slab(Polygon([(-.32, .2), (.32, .2), *(arch(.32, .32, (0, .55), 8)), (-.32, .2)]), .04, "inferno_b16_glow", at=(15.18, 0, 27.2), basis=turn(0, 90, 0))
    m.box((.7, .06, .5), (15.0, .2, 27.2), STEEL, turn(0, 0, 14))
    m.box((1.3, 1.1, .4), (-12.9, .55, -3.85), BRICK)
    m.box((1.36, .1, .46), (-12.9, 1.13, -3.85), STEEL)
    for i in range(7):
        m.tube([(-13.3 + i * .133, 0, -3.62), (-13.3 + i * .133, .9, -3.62)], .018, IRON, 6)
    return m


if __name__ == "__main__":
    asked = sys.argv[1:]
    makers = {"boiler": boiler, "door": door, "ceiling": ceiling, "walls": wall_panels, "channel": channel}
    for name, make in makers.items():
        if not asked or name in asked:
            write(name, {name: make()}, bake=3 if name == "door" else 2, texel=.25, folder=FOLDER, lods=name != "channel")
    if not asked or "wood" in asked:
        parts = wood()
        for name, m in parts.items():
            write("wood_" + name, {"wood_" + name: m}, texel=.3, folder=FOLDER)
        print("the wood has", sum(m.triangles() for m in parts.values()), "triangles")
