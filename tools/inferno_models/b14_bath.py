#!/usr/bin/env python3
"""Builds the swimming hall of the new Inferno's B14: vaults, arcades, tiled walls and the diving stage.

  python3 tools/inferno_models/b14_bath.py      Writes art/models/inferno_b14/<part>.glb

Places are the level's own, in meters, so every part stands at [0, 0]. tools/floors/inferno/b14.py gives them
their solid boxes. The east half is made here and the west half is its likeness. Needs shapely and mapbox_earcut.
"""
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "cathedral")]
from mesh import *

FOLDER = "inferno_b14"
VAULT, RIB, WALL, DADO, STONE, BLACK, BRASS, RED, GOLD = "inferno_b14_vault", "inferno_b14_rib", "inferno_b14_wall", "inferno_b14_dado", "marble_green", "marble_black", "hotel_brass", "inferno_b14_red", "inferno_b14_gold"

# The lines of the plan. Galleries lie between the shaft and an arcade; beyond an arcade is water.
INNER, OUTER = 7.6, 10.75 # Of a gallery's vault, from the middle of the shaft in x.
ARCADE = 11.0
NORTH_IN, NORTH_OUT, NORTH_ARCADE = 7.4, 4.25, 4.0 # In z.
SOUTH_IN, SOUTH_OUT, SOUTH_ARCADE = 22.6, 25.75, 26.0
FACE_X, FACE_S, FACE_N = 17.9, 28.9, -4.9
EAST_LINES = [-4.75, -0.375, NORTH_ARCADE, 7.6, 12.5333, 17.4667, 22.4, SOUTH_ARCADE, 28.8] # Columns along x = 11.
SOUTH_LINES = [-11.0, -7.4, -3.7, 0.0, 3.7, 7.4, 11.0] # Columns along z = 26, and those of the north arcade.
ARCH_SPRING, ARCH_TOP = 2.4, 3.22
NAVE_SPRING, NAVE_TOP = 3.3, 4.56
WALK = 0.15
HALF = 1.575
GALLERY_SPRING, GALLERY_TOP = 3.42, 4.5
MIRROR = np.diag([-1.0, 1.0, 1.0])
ALONG_Z = np.array([[0.0, 0, 1], [0, 1, 0], [1, 0, 0]]) # An outline's x runs along the world's z.


def curve(half, rise, steps=20, start=0.0, end=math.pi):
    t = np.linspace(start, end, steps + 1)
    return np.stack([half * np.cos(t), rise * np.sin(t)], 1)


def barrel(m, middle, half, spring, top, start, end, along="z", steps=20, material=VAULT):
    """A round ceiling seen from below. Its pattern runs along the curve in real meters."""
    c = curve(half, top - spring, steps)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    n = max(1, round(abs(end - start) / 2.5))
    runs = np.linspace(start, end, n + 1)
    rows, uv = [], []
    for (x, y), v in zip(c, far):
        rows.append([(middle + x, spring + y, r) if along == "z" else (r, spring + y, middle + x) for r in runs])
        uv += [(r, v) for r in runs]
    return m.grid(rows, material, flip=along == "z", uv=uv)


def rib(m, middle, half, spring, top, at, along="z", wide=0.3, deep=0.13, material=RIB, steps=20):
    c = curve(half + 0.01, top - spring + 0.01, steps)
    path = [(middle + x, spring + y, at) if along == "z" else (at, spring + y, middle + x) for x, y in c]
    normal = np.array([(-math.cos(t), -math.sin(t) * 1.2, 0) if along == "z" else (0, -math.sin(t) * 1.2, -math.cos(t)) for t in np.linspace(0, math.pi, steps + 1)])
    w = wide / 2
    m.sweep(path, [(-w, -0.05), (-w, deep * .45), (-w * .72, deep * .45), (-w * .72, deep), (w * .72, deep), (w * .72, deep * .45), (w, deep * .45), (w, -0.05)], material, up=normal)
    m.sweep(path, [(-w * .2, deep - .01), (-w * .2, deep + .014), (w * .2, deep + .014), (w * .2, deep - .01)], GOLD, up=normal)


def groin(m, cx, cz, half, spring, top, steps=12):
    """Where two galleries of one width meet in a corner."""
    rise = top - spring
    t = np.linspace(0, math.pi, steps * 2 + 1)
    across, up = half * np.cos(t), rise * np.sin(t)
    far = np.concatenate([[0], np.cumsum(np.hypot(np.diff(across), np.diff(up)))])
    for turned in range(4):
        rows, uv = [], []
        for x, y, v in zip(across, up, far):
            line = np.linspace(abs(x), half, 7)
            rows.append([{0: (cx + x, spring + y, cz + r), 1: (cx + x, spring + y, cz - r), 2: (cx + r, spring + y, cz + x), 3: (cx - r, spring + y, cz + x)}[turned] for r in line])
            uv += [(r, v) for r in line]
        m.grid(rows, VAULT, flip=turned in (0, 3), uv=uv)
    for a, b in (((-1, -1), (1, 1)), ((-1, 1), (1, -1))): # Ribs along the two creases.
        path = [(cx + x * a[0] * -1, spring + y, cz + x * a[1] * -1) for x, y in curve(half, rise, steps * 2)]
        up_ = np.array([(math.cos(q) * a[0] * .7, -math.sin(q) * 1.4, math.cos(q) * a[1] * .7) for q in np.linspace(0, math.pi, steps * 2 + 1)])
        m.sweep(path, [(-.09, -.05), (-.09, .05), (-.05, .1), (.05, .1), (.09, .05), (.09, -.05)], RIB, up=up_)
    m.lathe([[0, -.16], [.12, -.15], [.2, -.1], [.24, -.04], [.24, .05]], (cx, top, cz), GOLD, 20)


def column(m, x, z, low=WALK, high=ARCH_SPRING, r=0.215):
    m.lathe([[r * 1.55, 0], [r * 1.55, .16], [r * 1.38, .19], [r * 1.38, .3], [r * 1.25, .34], [r * 1.25, .36]], (x, low, z), BLACK, 8, turned=22.5)
    m.lathe([[r * 1.12, .36], [r * 1.12, .4], [r * 1.02, .42]], (x, low, z), BRASS, 24)
    n = 16 # Fluted, between two rings of brass.
    a = np.arange(n * 6) / (n * 6) * 2 * math.pi
    ring = r * (1 - .075 * np.abs(np.sin(a * n / 2)))
    tops = [low + .4, high - .46]
    m.grid([[(x + q * math.sin(t), y, z + q * math.cos(t)) for q, t in zip(ring, a)] for y in tops], STONE, flip=True, closed=True)
    m.lathe([[r * 1.05, -.47], [r * 1.12, -.45], [r * 1.12, -.41], [r * 1.05, -.39]], (x, high, z), BRASS, 24)
    m.lathe([[r * 1.0, -.4], [r * 1.02, -.3], [r * 1.25, -.24], [r * 1.25, -.17], [r * 1.5, -.13], [r * 1.5, -.06], [r * 1.72, -.03], [r * 1.72, .02]], (x, high, z), RIB, 8, turned=22.5)


def arcade(m, lines, at, axis, low_half=.26, thick=.5, top=4.7, columns=True, skip=()):
    """Flat arches from column to column, with a molding of brass round each."""
    holes, start, end = [], lines[0], lines[-1]
    body = rect(start - .24, ARCH_SPRING, end + .24, top)
    basis = ALONG_Z if axis == "z" else np.eye(3)
    where = (at, 0, 0) if axis == "z" else (0, 0, at)
    own = Mesh()
    for a, c in zip(lines, lines[1:]):
        half, mid = (c - a) / 2 - low_half, (a + c) / 2
        rise = min(ARCH_TOP - ARCH_SPRING, half * .62)
        t = np.linspace(0, math.pi, 25)
        hole = np.stack([mid + half * np.cos(t), ARCH_SPRING + rise * np.sin(t)], 1)
        body = body.difference(Polygon([(mid + half, ARCH_SPRING - 1), *hole, (mid - half, ARCH_SPRING - 1)]))
        for side in (1, -1):
            path = np.column_stack([hole, np.full(25, side * thick / 2)])
            own.sweep(path, [(-.03, -.01), (-.03, .03), (.02, .045), (.05, .03), (.05, -.01)], BRASS, up=(0, 0, side))
            wide = np.column_stack([mid + (half + .17) * np.cos(t), ARCH_SPRING + (rise + .17) * np.sin(t), np.full(25, side * thick / 2)])
            own.sweep(wide, [(-.1, -.01), (-.1, .022), (.1, .022), (.1, -.01)], DADO, up=(0, 0, side))
        # A keystone that steps out.
        for side in (1, -1):
            for w, h, d in ((.3, .5, .05), (.18, .6, .085)):
                own.box((w, h, d), (mid, ARCH_SPRING + rise + .17, side * (thick / 2 + d / 2)), RIB)
            own.box((.05, .5, .02), (mid, ARCH_SPRING + rise + .17, side * (thick / 2 + .095)), GOLD)
    own.slab(body, thick, WALL, edge=DADO)
    m.placed(own, where, basis)
    if columns:
        for q in lines:
            if q not in skip:
                column(m, *((at, q) if axis == "z" else (q, at)))


def lantern(m, at, out, y=2.02):
    """One of the red lamps: a tube of glass in a stepped brass holder. `out` is the way it faces, in x and z."""
    back = np.arctan2(out[0], out[1])
    basis = turn(0, math.degrees(back), 0)
    own = Mesh()
    for w, h, d in ((.26, .78, .03), (.18, .9, .05), (.09, 1.02, .07)):
        own.box((w, h, d), (0, 0, d / 2), BRASS)
    own.lathe([[0, -.3], [.03, -.3], [.05, -.27], [.09, -.25], [.105, -.2]], (0, 0, .17), BRASS, 14)
    own.lathe([[.085, -.2], [.085, .2]], (0, 0, .17), RED, 14)
    own.lathe([[.105, .2], [.09, .25], [.05, .27], [.03, .31], [0, .33]], (0, 0, .17), BRASS, 14)
    for a in range(4):
        q = a * math.pi / 2 + math.pi / 4
        own.box((.012, .42, .012), (.092 * math.sin(q), 0, .17 + .092 * math.cos(q)), BRASS)
    m.placed(own, (at[0], y, at[1]), basis)


def water_wall(m, lo, hi, at, axis, side, ribs, spring=NAVE_SPRING, lamps=()):
    """The far wall over the water, `side` the way it faces: dark tile below, bands, lighter tile over them, pilasters under the ribs."""
    own = Mesh()
    wide, mid = hi - lo, (lo + hi) / 2
    def strip(y0, y1, deep, material, w=wide, x=mid):
        own.box((w, y1 - y0, deep), (x, (y0 + y1) / 2, deep / 2), material)
    strip(-.05, 1.18, .05, DADO)
    strip(1.18, 1.24, .075, BLACK)
    strip(1.24, 1.29, .06, GOLD)
    strip(1.29, 2.82, .03, WALL)
    strip(2.82, 2.87, .06, GOLD)
    strip(2.87, 3.12, .05, DADO)
    strip(3.12, 3.24, .1, RIB)
    strip(3.24, spring + .06, .14, RIB)
    for q in ribs:
        q = min(max(q, lo + .2), hi - .2)
        for w, d in ((.56, .1), (.4, .15), (.2, .19)):
            own.box((w, 3.3, d), (q, 1.6, d / 2), RIB if w != .4 else DADO)
        own.box((.05, 3.0, .02), (q, 1.6, .2), GOLD)
        for i, w in enumerate((.6, .72, .84)):
            own.box((w, .09, .16 + i * .04), (q, 3.02 + i * .09, (.16 + i * .04) / 2), RIB)
    # Upright panels between them, sunk into a frame, with waves of brass.
    for a, c in zip(ribs, ribs[1:]):
        for k in range(2):
            x0 = a + .34 + k * (c - a - .1) / 2
            x1 = x0 + (c - a) / 2 - .5
            if x1 - x0 < .5:
                continue
            own.sweep([(x0, 1.42, .03), (x1, 1.42, .03), (x1, 2.7, .03), (x0, 2.7, .03)], [(-.035, -.01), (-.035, .02), (0, .035), (.035, .02), (.035, -.01)], DADO, up=(0, 0, 1), closed=True)
    waves = np.linspace(lo + .1, hi - .1, max(8, int(wide * 14)))
    own.sweep(np.column_stack([waves, 2.995 + .055 * np.sin(waves * 2 * math.pi / .3083), np.full(len(waves), .055)]), [(-.014, -.01), (-.014, .012), (.014, .012), (.014, -.01)], GOLD, up=(0, 0, 1))
    if axis == "z":
        basis = np.array([[0, 0, side], [0, 1, 0], [1, 0, 0]], float)
        m.placed(own, (at, 0, 0), basis)
    else:
        m.placed(own, (0, 0, at), np.diag([1.0, 1, side]))
    for q in lamps:
        out = (side, 0) if axis == "z" else (0, side)
        off = .2 if any(abs(q - w) < .2 for w in ribs) else .03
        lantern(m, (at + side * off, q) if axis == "z" else (q, at + side * off), out)


def sunburst(m, middle, at, side, half, high=True):
    """The end of a nave: rays of tile and brass round a half circle, over the water."""
    own = Mesh()
    own.box((half * 2, 1.3, .06), (0, .6, .03), DADO)
    own.box((half * 2, .07, .1), (0, 1.27, .05), BLACK)
    own.box((half * 2, .05, .085), (0, 1.33, .042), GOLD)
    own.box((half * 2, 3.4, .03), (0, 3.0, .015), WALL)
    n = 17
    outer = lambda a: min(half * .97 / max(abs(math.cos(a)), 1e-4), 1 / math.sqrt((math.cos(a) / (half * .98)) ** 2 + (math.sin(a) / 3.12) ** 2) if math.sin(a) > .05 else half * .97)
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        r0 = 1.12
        lift = (.05, .085)[i % 2]
        shape = Polygon([(r0 * math.cos(a0), r0 * math.sin(a0)), (outer(a0) * math.cos(a0), outer(a0) * math.sin(a0)), (outer(a1) * math.cos(a1), outer(a1) * math.sin(a1)), (r0 * math.cos(a1), r0 * math.sin(a1))])
        own.slab(shape, lift, (DADO, RIB)[i % 2], z=.03 + lift / 2, at=(0, 1.36, 0))
        if i:
            q = np.array([math.cos(a0), math.sin(a0)])
            own.sweep([(*(q * (r0 + .05)), .1), (*(q * (outer(a0) - .05)), .1)], [(-.014, 0), (-.014, .03), (.014, .03), (.014, 0)], GOLD, up=(0, 0, 1))
    for r, d, material in ((1.14, .16, BLACK), (1.06, .2, GOLD), (1.0, .22, DADO), (.62, .27, GOLD), (.57, .3, RIB)):
        own.slab(Polygon([(r * math.cos(t), r * math.sin(t)) for t in np.linspace(0, math.pi, 33)]), d, material, z=d / 2, at=(0, 1.36, 0))
    for i in range(7):
        a = math.pi * (i + .5) / 7
        own.box((.05, .3, .03), (.81 * math.cos(a), 1.36 + .81 * math.sin(a), .23), GOLD, turn(0, 0, math.degrees(a) - 90))
    m.placed(own, (middle, 0, at), np.diag([1.0, 1, side]))


def nave():
    """The east water: one long vault from the north wall to the south one."""
    parts = {}
    middle, half = (ARCADE + .25 + FACE_X) / 2, (FACE_X - ARCADE - .25) / 2
    lines = EAST_LINES
    for name, a, c in (("north", -5.0, 7.6), ("middle", 7.6, 22.4), ("south", 22.4, 29.0)):
        m = Mesh()
        barrel(m, middle, half, NAVE_SPRING, NAVE_TOP, a, c)
        for q in lines:
            if a <= q < c or (name == "south" and q == lines[-1]):
                rib(m, middle, half, NAVE_SPRING, NAVE_TOP, min(max(q, a + .16), 28.85), wide=.42, deep=.16)
        water_wall(m, max(a, FACE_N), min(c, FACE_S), FACE_X + .08, "z", -1, [q for q in lines if a - .1 <= q <= c + .1], lamps=[q for q in LAMPS_EAST if a <= q < c])
        parts[name] = m
    arc = {"north": lines[:4], "middle": lines[3:7], "south": lines[6:]}
    for name, some in arc.items():
        arcade(parts[name], some, ARCADE, "z", skip=(some[0],) if name != "north" else ())
    sunburst(parts["north"], middle, FACE_N - .08, 1, half)
    sunburst(parts["south"], middle, FACE_S + .08, -1, half)
    # Where the vault meets the walls, a cornice.
    return parts


STEP = 4.9333 / 2
LAMPS_EAST = [7.6 + STEP * (i - 4.5) for i in range(0, 13)]
LAMPS_SOUTH = [-9.25, -5.55, -1.85, 1.85, 5.55, 9.25]


def south_aisle():
    m = Mesh()
    middle, half = (SOUTH_ARCADE + .25 + FACE_S) / 2, (FACE_S - SOUTH_ARCADE - .25) / 2
    barrel(m, middle, half, NAVE_SPRING, NAVE_TOP - .1, -11.2, 11.2, "x", 16)
    for q in SOUTH_LINES[1:-1]:
        rib(m, middle, half, NAVE_SPRING, NAVE_TOP - .1, q, "x", steps=16)
    water_wall(m, -10.75, 10.75, FACE_S + .08, "x", -1, SOUTH_LINES, lamps=LAMPS_SOUTH)
    arcade(m, SOUTH_LINES, SOUTH_ARCADE, "x", skip=(-11.0, 11.0))
    return m


def beam(m, a, c, at, axis, faces):
    """Carries the galleries' vaults along the edge of the shaft."""
    own = Mesh()
    long, mid = c - a, (a + c) / 2
    own.box((long, 1.0, .5), (mid, 4.2, 0), RIB)
    for side in (1, -1):
        own.box((long, .1, .06), (mid, 3.78, side * .28), DADO)
        own.box((long, .035, .075), (mid, 3.86, side * .287), GOLD)
        own.box((long, .22, .05), (mid, 4.15, side * .275), DADO)
        own.box((long, .035, .075), (mid, 4.3, side * .287), GOLD)
        n = round(long / .3083)
        for i in range(n):
            own.box((.13, .14, .03), (a + (i + .5) * long / n, 4.15, side * .305), GOLD if i % 4 == 0 else RIB)
    m.placed(own, (at, 0, 0) if axis == "z" else (0, 0, at), ALONG_Z if axis == "z" else np.eye(3))


def globe(m, x, z, top=GALLERY_TOP, lit=True, y=3.28):
    m.lathe([[.015, 0], [.015, top - y - .3]], (x, y + .3, z), BRASS, 8)
    m.lathe([[.1, top - .09], [.13, top - .04], [.13, top + .02]], (x, 0, z), BRASS, 16)
    m.lathe([[0, -.27], [.05, -.26], [.07, -.22]], (x, y, z), BRASS, 14)
    m.lathe([[.06, -.225], [.17, -.17], [.225, -.05], [.225, .05], [.17, .17], [.06, .225]], (x, y, z), "inferno_b14_globe" if lit else "inferno_b14_globe_out", 20)
    m.lathe([[.232, -.03], [.24, 0], [.232, .03]], (x, y, z), BRASS, 20)
    m.lathe([[.07, .22], [.09, .25], [.05, .3], [.015, .32]], (x, y, z), BRASS, 14)


GLOBES = [(9.175, 11.0, True), (9.175, 15.0, False), (9.175, 19.93, True), (5.55, 24.175, False), (1.85, 24.175, True), (-1.85, 24.175, False), (-5.55, 24.175, True),
          (-9.175, 19.93, False), (-9.175, 15.0, True), (-9.175, 10.07, False), (0, 5.825, True), (5.55, 5.825, False), (-5.55, 5.825, True)]


def galleries():
    """The vaults over the walk, all round the shaft, and the beams that carry them."""
    east, south, north = Mesh(), Mesh(), Mesh()
    cx = (INNER + OUTER) / 2
    barrel(east, cx, HALF, GALLERY_SPRING, GALLERY_TOP, NORTH_IN, SOUTH_IN, steps=16)
    for q in (NORTH_IN + .1, 12.5333, 17.4667, SOUTH_IN - .1):
        rib(east, cx, HALF, GALLERY_SPRING, GALLERY_TOP, q, steps=16)
    groin(east, cx, (SOUTH_IN + SOUTH_OUT) / 2, HALF, GALLERY_SPRING, GALLERY_TOP)
    groin(east, cx, (NORTH_IN + NORTH_OUT) / 2, HALF, GALLERY_SPRING, GALLERY_TOP)
    beam(east, 7.0, 23.0, 7.36, "z", 1)
    for m, middle, z, lines in ((south, (SOUTH_IN + SOUTH_OUT) / 2, 22.36, (-7.5, -3.7, 0, 3.7, 7.5)), (north, (NORTH_IN + NORTH_OUT) / 2, 7.64, (-7.5, -3.7, 0, 3.7, 7.5))):
        barrel(m, middle, HALF, GALLERY_SPRING, GALLERY_TOP, -INNER, INNER, "x", 16)
        for q in lines:
            rib(m, middle, HALF, GALLERY_SPRING, GALLERY_TOP, q, "x", steps=16)
        beam(m, -7.12, 7.12, z, "x", 1)
    arcade(north, [-ARCADE, -7.4, -3.7, 3.7, 7.4, ARCADE], NORTH_ARCADE, "x", skip=(-ARCADE, ARCADE))
    # Little cornices where the vaults rest on the arcades.
    for x, z, on in GLOBES:
        globe(east if x > INNER else south if z > 15 else north, x, z, lit=on) if x > -INNER else None
    west = Mesh().placed(only(east, lambda name: "globe" not in name), basis=MIRROR)
    for x, z, on in GLOBES:
        if x < -INNER:
            globe(west, x, z, lit=on)
    return {"gallery_east": east, "gallery_west": west, "gallery_south": south, "gallery_north": north}


def only(mesh, keep):
    made = Mesh()
    made.parts = {name: parts for name, parts in mesh.parts.items() if keep(name)}
    return made


def ceiling():
    """Beams and sunk panels over the hall in front of the elevator, and over the two rooms beside it."""
    m = Mesh()
    top = 4.05
    def field(x0, z0, x1, z1, nx, nz):
        body = rect(x0, z0, x1, z1)
        sx, sz = (x1 - x0) / nx, (z1 - z0) / nz
        for i in range(nx):
            for j in range(nz):
                a, b, c, d = x0 + i * sx + .13, z0 + j * sz + .13, x0 + (i + 1) * sx - .13, z0 + (j + 1) * sz - .13
                body = body.difference(rect(a, b, c, d))
                m.sweep([(a, top + .02, b), (c, top + .02, b), (c, top + .02, d), (a, top + .02, d)], [(-.02, -.02), (-.02, .03), (.03, .05), (.05, .03), (.05, -.02)], GOLD, up=(0, -1, 0), closed=True)
                cx, cz = (a + c) / 2, (b + d) / 2
                w, h = (c - a), (d - b)
                m.box((w, .04, h), (cx, top + .3, cz), WALL)
                m.box((w * .62, .05, h * .62), (cx, top + .27, cz), DADO)
                m.box((w * .3, .05, h * .3), (cx, top + .25, cz), RIB)
        flat = np.array([[1.0, 0, 0], [0, 0, 1], [0, 1, 0]])
        m.slab(body, .32, RIB, at=(0, top + .16, 0), basis=flat)
    field(-10.75, 1.4, 10.75, 3.75, 12, 1)
    for x in (8.05, -10.75):
        field(x, -4.95, x + 2.7, 1.4, 1, 3)
    return m


def stage():
    """The diving stage: a stepped tower of tile that stands in the water, a stair behind it and two boards."""
    m = Mesh()
    tall = 2.25
    m.box((1.9, tall, 1.5), (0, tall / 2, 0), DADO)
    for i in range(4): # Stepped fins on its front corners.
        for s in (-1, 1):
            m.box((.16, tall - i * .32 + .1, .16 - i * .02), (s * (.95 + i * .13), (tall - i * .32 + .1) / 2, .62 - i * .1), RIB)
    for y in (.42, 1.2, 1.98):
        m.box((1.94, .05, 1.54), (0, y, 0), GOLD)
    for x in (-.42, 0, .42):
        m.box((.16, 1.3, .05), (x, 1.2, .77), RIB)
        m.box((.05, 1.36, .05), (x, 1.2, .79), GOLD)
    m.box((2.2, .12, 1.8), (0, tall + .06, 0), STONE)
    m.box((2.26, .035, 1.86), (0, tall + .02, 0), BRASS)
    # The board, out over the water, on its roller.
    m.box((.5, .05, 3.1), (0, tall + .28, 1.35), "inferno_b14_board")
    m.box((.52, .02, .06), (0, tall + .285, 2.88), BRASS)
    m.lathe([[.06, -.3], [.06, .3]], (0, tall + .19, .72), BRASS, 14, basis=turn(0, 0, 90))
    for x in (-.3, .3):
        m.box((.05, .2, .2), (x, tall + .2, .72), BRASS)
        m.box((.05, .24, .12), (x, tall + .23, -.12), BRASS)
    m.box((.66, .04, .1), (0, tall + .33, -.12), BRASS)
    # A second, low one at the side.
    m.box((.9, .75, 1.3), (1.75, .375, .1), DADO)
    m.box((.94, .05, 1.34), (1.75, .45, .1), GOLD)
    m.box((1.0, .1, 1.4), (1.75, .8, .1), STONE)
    m.box((.45, .045, 2.3), (1.75, .95, 1.0), "inferno_b14_board")
    m.box((.5, .1, .1), (1.75, .89, .55), BRASS)
    # Rails that curve down at the back, and a steep stair between them.
    for x in (-1.02, 1.02):
        m.tube([(x, tall + .12, .55), (x, tall + 1.0, .55)], .022, BRASS)
        m.tube([(x, tall + .12, -.75), (x, tall + 1.0, -.75)], .022, BRASS)
        m.tube([(x, tall + 1.0, .8), (x, tall + 1.0, .55), (x, tall + 1.0, -.75), (x, tall + .9, -.95), (x * .4, .95, -1.75), (x * .4, .1, -1.95)], .024, BRASS)
        m.tube([(x, tall + .55, .55), (x, tall + .55, -.75)], .014, BRASS)
    for i in range(9):
        y = .25 + i * .25
        m.box((.62, .04, .2), (0, y, -1.72 + i * .1), STONE)
    for x in (-.33, .33):
        m.tube([(x, 0, -1.85), (x, tall + .05, -.88)], .03, BRASS)
    # Two lamps, for whoever is out on the water.
    for x in (-1.02, 1.02):
        m.lathe([[.03, 0], [.09, .03], [.09, .07], [.05, .1]], (x, tall + 1.02, .55), BRASS, 14)
        m.lathe([[.05, .1], [.1, .16], [.115, .26], [.09, .36], [.04, .4]], (x, tall + 1.02, .55), RED, 16)
        m.lathe([[.05, .39], [.055, .42], [.0, .47]], (x, tall + 1.02, .55), BRASS, 12)
    return m


def chair():
    """The attendant's tall chair. It stands in the water."""
    m = Mesh()
    oak = "inferno_b14_oak"
    feet = [(-.42, .52), (.42, .52), (-.42, -.42), (.42, -.42)]
    for x, z in feet:
        m.tube([(x, 0, z), (x * .72, 1.72, z * .55)], .034, oak, 8)
        m.lathe([[.045, 0], [.045, .12], [.036, .13]], (x, 0, z), BRASS, 10)
    for i in range(5):
        k = .2 + i * .17
        x, z = .42 * (1 - .28 * k), .52 * (1 - .45 * k)
        m.box((x * 2 + .04, .035, .09), (0, 1.72 * k, z + .02), oak)
        if i % 2:
            for s in (-1, 1):
                m.tube([(s * x, 1.72 * k, z), (s * x, 1.72 * k, -.42 * (1 - .45 * k))], .016, oak, 6)
    m.box((.66, .045, .56), (0, 1.74, 0), oak)
    for i in range(6):
        m.box((.085, .02, .52), (-.27 + i * .108, 1.773, 0), oak)
    for x in (-.33, .33): # Arms that end in a curl.
        m.tube([(x, 1.75, .22), (x, 2.02, .24)], .02, oak)
        t = np.linspace(0, 1.6 * math.pi, 14)
        m.tube([(x, 2.03, -.24), (x, 2.04, .2), *[(x, 2.04 - .05 + .05 * math.cos(q), .2 + .05 * math.sin(q)) for q in t[1:]]], .02, oak)
        m.tube([(x, 1.75, -.24), (x, 2.42, -.36)], .024, oak)
    m.slab(Polygon([(-.33, 0), (.33, 0), (.33, .3), (.24, .42), (.12, .5), (-.12, .5), (-.24, .42), (-.33, .3)]), .025, oak, at=(0, 1.95, -.31), basis=turn(-10, 0, 0))
    m.tube([(-.2, 2.6, -.36), (.2, 2.6, -.36)], .012, BRASS)
    return m


def lanes(first=-3.6):
    """Cork floats on two ropes, which once parted the lanes. One has come loose and drifted."""
    m = Mesh()
    z = np.arange(first, 27.6, .17)
    for x0, drift in ((13.35, 0), (15.6, 1)):
        x = x0 + .07 * np.sin(z * .55 + x0) + (1.5 * np.clip((z - 12) / 15, 0, 1) ** 2 * np.cos((z - 12) * .28) if drift else 0)
        m.tube(np.column_stack([x, np.full(len(z), .115), z])[::2], .006, "inferno_b14_board", 4)
        for i in range(len(z)):
            if i % 26 == 25:
                continue
            way = np.degrees(np.arctan2(np.gradient(x)[i], .17))
            m.lathe([[0, -.055], [.032, -.05], [.045, -.02], [.045, .02], [.032, .05], [0, .055]], (x[i], .115, z[i]), "inferno_b14_red_float" if (i // 13) % 3 == 0 else "inferno_b14_board", 10, basis=turn(90, way, 0), sharp=80)
    return m


def ladder():
    """Two brass rails that go over the curb and down into the water."""
    m = Mesh()
    for x in (-.24, .24):
        t = np.linspace(0, math.pi, 14)
        m.tube([(x, .15, -.42), (x, .75, -.42), *[(x, .75 + .27 * math.sin(q), -.15 - .27 * math.cos(q)) for q in t[1:-1]], (x, .75, .12), (x, -.05, .12)], .02, BRASS, 10)
        m.lathe([[.05, 0], [.045, .02], [.024, .03]], (x, .15, -.42), BRASS, 12)
    m.box((.46, .025, .07), (0, .04, .12), BRASS)
    m.box((.46, .025, .07), (0, .3, .12), BRASS)
    return m


def off_the_walls(m):
    """Lifts what lies in the plane of the shell's walls 8 mm off them, or the two flicker."""
    for ps in m.parts.values():
        for p in ps:
            for axis, wall in ((2, 28.9), (2, -4.9), (0, 17.9), (0, -17.9)):
                flat = np.abs(p[0][:, axis] - wall) < 1.5e-3
                p[0][flat, axis] = wall - .008 * np.sign(wall)
    return m


if __name__ == "__main__":
    texel = .25
    for name, m in nave().items():
        write("nave_east_" + name, {name: off_the_walls(m)}, texel=texel, folder=FOLDER)
        write("nave_west_" + name, {name: Mesh().placed(m, basis=MIRROR)}, texel=texel, folder=FOLDER)
        print("nave", name, m.triangles())
    for name, m in {"aisle_south": south_aisle(), "ceiling": ceiling(), **galleries()}.items():
        write(name, {name: off_the_walls(m)}, texel=texel, folder=FOLDER)
        print(name, m.triangles())
    for name, m in {"stage": stage(), "chair": chair(), "ladder": ladder(), "lanes_east": lanes(), "lanes_west": Mesh().placed(lanes(1.6), basis=MIRROR)}.items():
        write(name, {name: m}, bake=2 if name == "stage" else 3, texel=.1, folder=FOLDER)
        print(name, m.triangles())
