#!/usr/bin/env python3
"""Cuts the cathedral's stonework: piers, arcades, vaults, windows and tracery.

  python3 tools/cathedral/stone.py      Writes art/models/cathedral/<part>.glb

The sizes come from tools/floors/cathedral_kit.py, which also places the parts. A wall bay stands with its
middle at x = 0, its face toward +z, and y = 0 on the nave's floor (level 76).
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from cathedral_kit import *
from mesh import *

ASHLAR, CARVED, WEB = "cathedral_ashlar", "cathedral_carved", "cathedral_web"


def circle(r, sides=8, at=(0, 0), start=0.0):
    a = np.linspace(0, 2 * math.pi, sides, endpoint=False) + start
    return np.stack([at[0] + r * np.cos(a), at[1] + r * np.sin(a)], 1)


# Moldings: outlines of [across, out], with out toward the open space.
RIB = [(-0.1, -0.05), (-0.1, 0.06), (-0.055, 0.1), (-0.045, 0.16), (0, 0.2), (0.045, 0.16), (0.055, 0.1), (0.1, 0.06), (0.1, -0.05)]
WIDE_RIB = [(q[0] * 1.9, q[1] * 1.25) for q in RIB]
SMALL_RIB = [(q[0] * 0.72, q[1] * 0.7) for q in RIB]
CRYPT_RIB = [(q[0] * 1.36, q[1]) for q in RIB] # Stands proud of the walls it runs down, so the two never lie in one plane
STRING = [(-0.05, 0), (-0.05, 0.05), (0.0, 0.11), (0.05, 0.13), (0.09, 0.11), (0.1, 0.0)]


def capital(m, at, r, height=0.34, sides=16, abacus=1.5):
    """A bell-shaped capital with a ring below and an eight-sided slab on top."""
    m.lathe([[r, 0], [r * 1.16, 0.02], [r * 1.16, 0.05], [r, 0.07], [r * 1.02, height * 0.45], [r * 1.3, height * 0.72], [r * 1.42, height * 0.78]], at, CARVED, sides)
    m.lathe([[r * abacus, height * 0.78], [r * abacus * 1.05, height * 0.84], [r * abacus * 1.05, height * 0.96], [0, height * 0.96]], at, CARVED, 8, turned=22.5)


def pier(radius=PIER, height=ARCADE_SPRING, shafts=4):
    """A round pier with shafts set against it."""
    m = Mesh()
    base = [[radius * 1.5, 0], [radius * 1.5, 0.14], [radius * 1.42, 0.2], [radius * 1.42, 0.32], [radius * 1.34, 0.42]]
    m.lathe(base, (0, 0, 0), CARVED, 8, turned=22.5)
    m.lathe([[radius * 1.36, 0.42], [radius * 1.3, 0.47], [radius * 1.1, 0.49], [radius * 1.17, 0.55], [radius, 0.58], [radius, height - 0.36]], (0, 0, 0), ASHLAR, 20)
    for i in range(shafts):
        a = math.pi * 2 * i / shafts
        x, z = radius * 1.08 * math.sin(a), radius * 1.08 * math.cos(a)
        m.lathe([[0.1, 0.42], [0.075, 0.5], [0.068, 0.56], [0.068, height - 0.34]], (x, 0, z), CARVED, 9)
    capital(m, (0, height - 0.38, 0), radius * 1.06, 0.38, 20, 1.42)
    return m


def shaft(m, x, z, low, high, r=0.075, cap=True):
    """A slim column against a wall."""
    m.lathe([[r, low], [r, high - (0.24 if cap else 0)]], (x, 0, z), CARVED, 10)
    if cap:
        capital(m, (x, high - 0.25, z), r, 0.26, 10, 1.9)


def arch_molding(m, half, spring, rise, z, profile, x=0.0, material=CARVED, steps=8):
    """Runs a molding round an arch, on the face at z. It points at whoever looks from +z."""
    path = np.column_stack([arch(half, rise, (x, spring), steps), np.full(steps * 2 + 1, z)])
    m.sweep(path, profile, material, up=(0, 0, 1 if z > 0 else -1))


HOOD = [(-0.02, 0), (-0.02, 0.05), (0.03, 0.09), (0.09, 0.06), (0.12, 0.0)]
ROLL = [(-0.07, -0.02), (-0.065, 0.035), (-0.02, 0.06), (0.03, 0.05), (0.05, 0.0), (0.05, -0.02)]


def bay_wall(upper, width=BAY, way=None):
    """One bay of the great vessel's wall, `width` wide, from the arcade to the vault. `upper` is "gallery" for the open
    passage on the north or "window" for glass on the south. The face is at z = +WALL / 2. `way` leaves the parapet out of the gallery's
    left (0) or right (1) opening, to walk through."""
    m = Mesh()
    half = width / 2
    body = rect(-half, ARCADE_SPRING, half, WALL_TOP)
    arcade_half = half - PIER * 0.92
    body = body.difference(Polygon(np.vstack([[(arcade_half, ARCADE_SPRING - 1)], arch(arcade_half, ARCADE_RISE, (0, ARCADE_SPRING)), [(-arcade_half, ARCADE_SPRING - 1)]])))
    # The gallery: two openings under a foil, with a slim column between.
    low = GALLERY + 0.02
    spots = [-TRI_AT, TRI_AT] if width < 5 else [-TRI_AT * 2, 0, TRI_AT * 2]
    pair = [opening(TRI_HALF, TRI_SPRING, TRI_RISE, low, x) for x in spots]
    body = body.difference(unary_union(pair + [foil((a + b) / 2, TRI_SPRING + TRI_RISE + 0.12, 0.27) for a, b in zip(spots, spots[1:])]))
    clear = CLERE_HALF
    if upper == "gallery":
        body = body.difference(opening(clear, CLERE_SPRING, CLERE_RISE, PASSAGE + 0.02))
    else:
        body = body.difference(opening(clear, CLERE_SPRING, CLERE_RISE, CLERE_SILL))
    m.slab(body, WALL, ASHLAR, edge=CARVED)
    for z in (WALL / 2, -WALL / 2):
        arch_molding(m, arcade_half, ARCADE_SPRING, ARCADE_RISE, z, HOOD)
        for x in spots if z > 0 else []:
            arch_molding(m, TRI_HALF, TRI_SPRING, TRI_RISE, z, HOOD, x)
        arch_molding(m, clear, CLERE_SPRING, CLERE_RISE, z, HOOD)
    path = [(-half, 0, WALL / 2), (half, 0, WALL / 2)]
    for y in (GALLERY - 0.12, PASSAGE - 0.14):
        m.sweep(np.array(path) + [0, y, 0], [(-q[0], q[1]) for q in STRING], CARVED, up=(0, 0, 1))
    # Balustrades, and columns between the openings.
    z = 0.0
    if width < 5:
        m.box((0.26, 0.2, 0.34), (0, low + 0.1, z), CARVED)
        shaft(m, 0, WALL / 2 - 0.02, low + 0.2, TRI_SPRING + 0.02, 0.07)
    for i, x in enumerate(spots):
        if i != way:
            balustrade(m, x, TRI_HALF, low, 0.02)
        for s in (-1, 1):
            m.lathe([[0.05, low], [0.05, TRI_SPRING]], (x + s * (TRI_HALF - 0.01), 0, WALL / 2 - 0.06), CARVED, 8)
    if upper == "gallery":
        balustrade(m, 0, clear, PASSAGE, 0.02, plain=True)
    # The vault stands on shafts that come down to the arcade's capitals. Half of each belongs to the next bay.
    return m


def balustrade(m, x, half, low, z, high=1.02, plain=False):
    """A pierced parapet across an opening. A plain one, for up high, has only its arches."""
    count = max(2, round(half * 2 / (0.44 if plain else 0.36)))
    step = half * 2 / count
    m.box((half * 2, 0.1, 0.2), (x, low + 0.05, z), CARVED)
    m.sweep([(x - half, low + high, z), (x + half, low + high, z)], [(-0.12, -0.05), (-0.12, 0.02), (-0.06, 0.05), (0.06, 0.05), (0.12, 0.02), (0.12, -0.05)], CARVED)
    panel = rect(-half, low + 0.1, half, low + high - 0.05)
    holes = [] if plain else [foil(-half + step * (i + 0.5), low + high * 0.72, step * 0.4, 4, math.pi / 4, 2) for i in range(count)]
    holes += [opening(step * 0.33, low + high * (0.6 if plain else 0.36), step * 0.42, low + 0.16, -half + step * (i + 0.5), 2) for i in range(count)]
    m.slab(panel.difference(unary_union(holes)), 0.09, CARVED, at=(x, 0, z))


def bay_shafts():
    """The three shafts between two bays, from the capital to the vault."""
    m = Mesh()
    for x, z, r in ((-0.14, WALL / 2 + 0.03, 0.06), (0, WALL / 2 + 0.09, 0.085), (0.14, WALL / 2 + 0.03, 0.06)):
        m.lathe([[r, ARCADE_SPRING + 0.02], [r, VAULT_SPRING - 0.3]], (x, 0, z), CARVED, 9)
    m.lathe([[0.1, 0], [0.26, 0.1], [0.24, 0.16], [0.2, 0.2], [0.23, 0.3], [0.33, 0.44], [0.36, 0.46], [0.36, 0.54], [0.0, 0.54]], (0, VAULT_SPRING - 0.5, WALL / 2 + 0.02), CARVED, 12)
    return m


def web_profile(b, rise, steps=10):
    """How high the vault is above its springing: rows of [share of the half width, height]."""
    q = pointed(b, rise, steps)
    return np.stack([q[:, 0] / b, q[:, 1]], 1)[::-1] # From the crown to the wall.


def vault(a, b, rise, rib=RIB, wide=WIDE_RIB, steps=8, boss=0.2, cross=True, tierceron=False, ends=(True, True)):
    """A rib vault over x -a..a and z -b..b, springing from y = 0. The main arches span z."""
    m = Mesh()
    t = web_profile(b, rise, steps)
    for along, mine, other in ((0, a, b), (2, b, a)):
        # Between the diagonals, the height depends only on the smaller share.
        for sm in (-1, 1):
            for so in (-1, 1):
                rows = []
                for share, y in t:
                    p, q = np.zeros(3), np.zeros(3)
                    p[1] = q[1] = y
                    p[along], q[along] = sm * share * mine, sm * share * mine
                    p[2 - along], q[2 - along] = so * share * other, so * other
                    rows.append([p, q])
                rows = np.array(rows)
                n = np.cross(rows[1][1] - rows[0][1], rows[0][1] - rows[0][0])
                m.grid(rows, WEB, flip=n[1] > 0)
                m.grid(rows + [0, 0.12, 0], WEB, flip=n[1] <= 0) # Seen from the roof.
    if cross:
        for s in (-1, 1):
            path = np.array([[share * a * sg, y, share * b * sg * s] for sg, run in ((1, t[::-1]), (-1, t[1:])) for share, y in run])
            m.sweep(path, rib, CARVED, up=inward(path))
    for sx, there in zip((-1, 1), ends): # Half of the arch between two bays, so that two together make one.
        if there:
            path = np.array([[sx * a, y, share * b * sg] for sg, run in ((1, t[::-1]), (-1, t[1:])) for share, y in run])
            half = [q for q in wide if q[0] <= 0.001] + [(0, -0.05)]
            half = half if _side(path, sx) else [(-q[0], q[1]) for q in half]
            m.sweep(path, half, CARVED, up=inward(path))
    for sz in (-1, 1):
        path = np.array([[share * a * sg, y, sz * (b - 0.03)] for sg, run in ((1, t[::-1]), (-1, t[1:])) for share, y in run])
        m.sweep(path, SMALL_RIB, CARVED, up=inward(path))
    top = t[0][1]
    for path in ([(-a, top, 0), (0, top, 0), (a, top, 0)], [(0, top, -b), (0, top, 0), (0, top, b)]):
        m.sweep(path, SMALL_RIB, CARVED, up=(0, -1, 0))
    if boss:
        m.lathe([[0, -0.24], [boss * 0.55, -0.22], [boss * 0.95, -0.15], [boss, -0.08], [boss * 0.8, 0]], (0, top, 0), CARVED, 14)
    return m


def inward(path):
    """For a rib: down and toward the middle, square to the path."""
    along = np.gradient(path, axis=0)
    flat = np.array([1, 0, 1]) * (path[0] - path[-1])
    flat = flat / np.linalg.norm(flat)
    normal = np.cross(np.cross(flat, (0, 1, 0)), along)
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    middle = path[len(path) // 2]
    if normal[len(path) // 2][1] > 0:
        normal = -normal
    return normal


def _side(path, sx):
    """Whether the sweep's own side points out of the bay here."""
    k = len(path) // 2
    along = path[k + 1] - path[k - 1]
    side = np.cross(along, (0, -1, 0))
    return side[0] * sx > 0


def hall_window():
    """The window in the stair hall: two lancets, and a stone sill that sits over the floor's plain one."""
    m = tracery(0.55, 1.1, 2.75, 0.65, 2, 0.12, 0.05, wall=0.3)
    m.box((1.34, 0.06, 0.40), (0, 1.07, 0), CARVED)
    m.box((1.26, 0.04, 0.36), (0, 1.02, 0), CARVED)
    return m


def tracery(half, sill, spring, rise, lights, thick=0.16, bar=0.07, wall=0.0):
    """The stone bars of a window with `lights` lancets, their heads, and foils above. With `wall`, it also fills
    the corners of the square hole that the floor's data leaves in a wall that thick."""
    m = Mesh()
    if wall:
        m.slab(rect(-half, sill, half, spring + rise).difference(opening(half, spring, rise, sill)), wall, ASHLAR, edge=CARVED)
        for z in (wall / 2, -wall / 2):
            arch_molding(m, half, spring, rise, z, HOOD)
    whole = opening(half, spring, rise, sill)
    inner = opening(half - bar, spring, rise * (half - bar) / half, sill + bar)
    wide = (half - bar) * 2 / lights
    holes, r = [], wide / 2 - bar / 2
    head = spring - (0.0 if lights > 1 else -10)
    holes = [opening(r, head - r * 0.2, r * 1.45, sill + bar, -half + bar + wide * (i + 0.5), 6) for i in range(lights)]
    top = head + r * 1.25 + bar
    if lights == 2:
        room = rise - (top - spring) - bar
        holes.append(foil(0, spring + rise * 0.6, min(half * 0.46, 0.75), 4, math.pi / 4, 6))
    elif lights == 3:
        tall = head + rise * 0.3
        holes[1] = opening(r, tall - r * 0.2, r * 1.45, sill + bar, 0, 6)
        holes += [foil(x, head + r * 1.75 + bar * 1.4, r * 0.66, 4, math.pi / 4, 6) for x in (-wide * 0.82, wide * 0.82)] + [foil(0, spring + rise * 0.8, r * 0.62, 4, 0, 6)]
    elif lights > 3:
        big = half * 0.44
        holes += [foil(0, spring + rise * 0.52, big, 6, math.pi / 6, 6)]
        holes += [foil(s * half * 0.58, spring + rise * 0.24, half * 0.18, 4, 0, 6) for s in (-1, 1)]
        holes += [foil(0, spring + rise * 0.86, half * 0.1, 3, math.pi / 2, 5)]
    frame = whole.difference(unary_union([q.intersection(inner) for q in holes]))
    m.slab(frame, thick, CARVED)
    if spring - sill > 3.4: # Iron bars across tall lights.
        for y in np.arange(sill + 1.3, spring - 0.5, 1.3):
            m.box((half * 2 - 0.05, 0.035, 0.03), (0, y, 0.0), "#iron")
    return m


def rose(r, petals=12, thick=0.24):
    """A round window: a middle foil, petals round it, and small rounds at the edge."""
    m = Mesh()
    whole = Point(0, 0).buffer(r, 24)
    holes = [foil(0, 0, r * 0.2, 6, 0, 6)]
    for i in range(petals):
        a = 2 * math.pi * i / petals
        petal = unary_union([Polygon([(r * 0.27, -r * 0.045), (r * 0.62, -r * 0.125), (r * 0.62, r * 0.125), (r * 0.27, r * 0.045)]), Point(r * 0.62, 0).buffer(r * 0.125, 6)])
        c, s = math.cos(a), math.sin(a)
        holes.append(Polygon([(x * c - y * s, x * s + y * c) for x, y in petal.exterior.coords]))
        b = a + math.pi / petals
        holes.append(foil(r * 0.84 * math.cos(b), r * 0.84 * math.sin(b), r * 0.105, 4, b, 4))
    m.slab(whole.difference(unary_union(holes)), thick, CARVED)
    m.slab(rect(-r, -r, r, r).difference(whole), 0.3, ASHLAR) # The square hole's corners.
    ring = np.column_stack([circle(r, 48), np.zeros(48)])
    for z in (1, -1):
        m.sweep(ring + [0, 0, z * thick / 2], [(-0.1, 0), (-0.06, 0.07), (0.06, 0.07), (0.1, 0)], CARVED, up=(0, 0, z), closed=True)
    return m


def end_wall(width, low, high, holes, thick=0.3, edge=CARVED):
    """A flat wall with holes, its face at both sides."""
    return Mesh().slab(rect(-width / 2, low, width / 2, high).difference(unary_union(holes)), thick, ASHLAR, edge=edge)


def great_pier():
    """A pier at the crossing, eight shafts, all the way up to the vault."""
    m = Mesh()
    r = CROSS_PIER
    m.lathe([[r * 1.45, 0], [r * 1.45, 0.2], [r * 1.35, 0.28], [r * 1.35, 0.45], [r * 1.22, 0.55]], (0, 0, 0), CARVED, 8, turned=22.5)
    m.lathe([[r * 1.2, 0.55], [r * 0.98, 0.62], [r * 0.95, VAULT_SPRING - 0.45]], (0, 0, 0), ASHLAR, 16)
    for i in range(8):
        a = math.pi / 4 * i
        k = 0.1 if i % 2 else 0.14
        m.lathe([[k * 1.5, 0.55], [k * 1.1, 0.64], [k, 0.7], [k, VAULT_SPRING - 0.45]], (r * 1.02 * math.sin(a), 0, r * 1.02 * math.cos(a)), CARVED, 9)
    for y in (GALLERY - 0.12, PASSAGE - 0.14):
        m.lathe([[r * 1.0, y - 0.04], [r * 1.3, y + 0.03], [r * 1.3, y + 0.08], [r, y + 0.12]], (0, 0, 0), CARVED, 16)
    capital(m, (0, VAULT_SPRING - 0.5, 0), r * 1.06, 0.5, 20, 1.4)
    return m


def buttress():
    """A flying buttress over the roof walk, from the nave wall at z = 0 out to a pier at z = REACH, with a way
    through under it. y = 0 is the walk."""
    m = Mesh()
    reach = 3.35
    curve = np.array([(z, 2.55 + 1.55 * math.sqrt(max(0, 1 - (z / reach) ** 2)) - 0.55 * (z / reach)) for z in np.linspace(0.0, reach, 11)])
    top = [(reach + 0.05, 3.0), (0.0, 4.75)]
    flyer = Polygon([(0, curve[0][1]), *curve[1:], *top])
    m.slab(flyer, 0.34, ASHLAR, edge=CARVED, basis=np.array([[0, 0, 1.0], [0, 1, 0], [1, 0, 0]]))
    m.sweep([(0, 4.78, 0), (0, 3.02, reach + 0.05)], [(-0.24, 0), (-0.24, 0.06), (0, 0.16), (0.24, 0.06), (0.24, 0)], CARVED, up=(0, 1, 0), caps=True)
    m.box((0.62, 3.1, 0.46), (0, 1.55, reach + 0.02), ASHLAR)
    m.lathe([[0.44, 3.1], [0.44, 3.22], [0.36, 3.3], [0.3, 3.32], [0.3, 3.9], [0.38, 3.95], [0.38, 4.02], [0.27, 4.06], [0.03, 5.5], [0, 5.5]], (0, 0, reach + 0.02), CARVED, 4, turned=45)
    m.ball(0.09, (0, 5.56, reach + 0.02), CARVED, 8)
    return m


def parapet():
    """One meter of the wall along the roof's edge."""
    m = Mesh()
    balustrade(m, 0, 0.955, 0, 0, 1.15)
    return m


def loft_front():
    """The organ loft's front, across the nave at x = 0 with its face toward +x and its floor at y = 0."""
    m = Mesh()
    b = Mesh()
    balustrade(b, 0, SOUTH_LINE - MIDDLE - WALL / 2, 0.0, 0)
    b.box((HALF * 2, 0.42, 0.5), (0, -0.21, -0.05), ASHLAR)
    b.sweep([(-HALF, -0.12, 0.2), (HALF, -0.12, 0.2)], [(-q[0], q[1]) for q in STRING], CARVED, up=(0, 0, 1))
    half = HALF - 0.1
    b.slab(rect(-HALF, ARCADE_SPRING - GALLERY - 0.0, HALF, -0.42).difference(Polygon(np.vstack([[(half, -5)], arch(half, ARCADE_RISE - 0.05, (0, ARCADE_SPRING - GALLERY)), [(-half, -5)]]))), 0.4, ASHLAR, z=-0.05, edge=CARVED)
    for z in (0.15, -0.25):
        path = np.column_stack([arch(half, ARCADE_RISE - 0.05, (0, ARCADE_SPRING - GALLERY)), np.full(25, z)])
        b.sweep(path, HOOD, CARVED, up=(0, 0, 1 if z > 0 else -1))
    return m.placed(b, basis=turn(y=90))


def crypt_column():
    m = Mesh()
    m.lathe([[0.42, 0], [0.42, 0.14], [0.36, 0.2], [0.33, 0.28]], (0, 0, 0), CARVED, 8, turned=22.5)
    m.lathe([[0.3, 0.28], [0.25, 0.32], [0.24, 1.4]], (0, 0, 0), CARVED, 16)
    m.lathe([[0.24, 1.4], [0.28, 1.42], [0.28, 1.46], [0.24, 1.48], [0.27, 1.6], [0.38, 1.78]], (0, 0, 0), CARVED, 16)
    m.box((0.86, 0.14, 0.86), (0, 1.87, 0), CARVED)
    return m


PARTS = {
    "pier": pier, "great_pier": great_pier, **{f"bay_{kind}_{round(w * 100)}": (lambda kind=kind, w=w: bay_wall(kind, w)) for kind, w in (("gallery", BAY), ("window", BAY), ("gallery", LOFT_BAY), ("window", LOFT_BAY),
        ("gallery", TRANSEPT_BAY), ("gallery", CHOIR_BAY), ("window", CHOIR_BAY), ("window", CROSS_HALF * 2))}, "bay_shafts": bay_shafts,
    "bay_gallery_right_335": lambda: bay_wall("gallery", LOFT_BAY, 1), "bay_window_left_335": lambda: bay_wall("window", LOFT_BAY, 0),
    "bay_gallery_right_398": lambda: bay_wall("gallery", TRANSEPT_BAY, 1), "bay_gallery_left_398": lambda: bay_wall("gallery", TRANSEPT_BAY, 0),
    "vault_nave": lambda: vault(BAY / 2, HALF, VAULT_RISE), "vault_loft": lambda: vault(LOFT_BAY / 2, HALF, VAULT_RISE), "vault_crossing": lambda: vault(CROSS_HALF, HALF, VAULT_RISE, boss=0.32),
    "vault_choir": lambda: vault(CHOIR_BAY / 2, HALF, VAULT_RISE, boss=0.26), "vault_transept": lambda: vault(TRANSEPT_BAY / 2, CROSS_HALF - 0.23, VAULT_RISE),
    "vault_aisle": lambda: vault(BAY / 2, AISLE / 2, ARCADE_RISE - 0.05, SMALL_RIB, RIB, 7, 0.12), "vault_aisle_loft": lambda: vault(LOFT_BAY / 2, AISLE / 2, ARCADE_RISE - 0.05, SMALL_RIB, RIB, 7, 0.12),
    "vault_porch": lambda: vault(LOFT_BAY / 2, HALF, ARCADE_RISE - 0.05, SMALL_RIB, RIB, 7, 0.16),
    "vault_aisle_wide": lambda: vault(CROSS_HALF, AISLE / 2, ARCADE_RISE - 0.05, SMALL_RIB, RIB, 7, 0.12), "vault_aisle_choir": lambda: vault(CHOIR_BAY / 2, AISLE / 2, ARCADE_RISE - 0.05, SMALL_RIB, RIB, 7, 0.12),
    "vault_chapel": lambda: vault(TRANSEPT_BAY / 2, CHOIR_BAY / 2, ARCADE_RISE - 0.05, SMALL_RIB, RIB, 7, 0.12),
    "vault_crypt": lambda: vault(2.0, 2.0, 1.55, SMALL_RIB, CRYPT_RIB, 7, 0.0, cross=False),
    "crypt_column": crypt_column, "buttress": buttress, "parapet": parapet,
    "tracery_hall": hall_window,
    "tracery_clere": lambda: tracery(CLERE_HALF, CLERE_SILL, CLERE_SPRING, CLERE_RISE, 3), "tracery_aisle": lambda: tracery(*AISLE_WINDOW, 2, wall=0.3), "tracery_tri": lambda: tracery(*TRI_WINDOW, 2, 0.12, 0.05, wall=0.3),
    "tracery_east": lambda: tracery(*EAST_WINDOW, 5, 0.26, 0.1, wall=0.3), "tracery_north": lambda: tracery(*NORTH_WINDOW, 4, 0.2, 0.08, wall=0.3), "rose": lambda: rose(ROSE[1]), "loft_front": loft_front,
}


if __name__ == "__main__":
    wanted = sys.argv[1:] or PARTS
    for name in wanted:
        made = PARTS[name]()
        if "#iron" in made.parts:
            made.parts["cathedral_iron"] = made.parts.pop("#iron")
        write(name, {name: made}, texel=0.25 if "vault" in name or "bay" in name else 0.12)
