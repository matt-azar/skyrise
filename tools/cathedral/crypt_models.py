#!/usr/bin/env python3
"""Cuts the crypt's stone and oak: what finishes its vaults, the bishops' tomb chests, the altar, Saint Peter's
niche, and the font with its cover. The figures on them are scans: see crypt_scans.py.

  python3 tools/cathedral/crypt_models.py [NAME...]      Writes art/models/cathedral_crypt/<part>.glb

tools/floors/cathedral_crypt.py places them. The sizes it shares are TOMB, ALTAR and FONT.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from cathedral_crypt import ALTAR, FONT, PICTURES, TOMB
from cathedral_kit import CARVED, OAK_LOOSE, ROUGH, math
from mesh import *
from shapely import affinity
from shapely.geometry import LineString

GILDED = "cathedral_choir_gilt"
LINENS = "cathedral_crypt_linen"
FRAME_DARK = "cathedral_model_oak"
BLUE = "cathedral_choir_blue"


# --- The hall's edges, where the vaults stop short of the walls -----------------------------------

def edge():
    """A wall 4 m wide over an arch, from the vault's springing to the ceiling. Its face is at z = 0."""
    m = Mesh()
    hole = Polygon(np.vstack([[(1.83, 1.9)], arch(1.83, 1.53, (0, 2.0), 14), [(-1.83, 1.9)]]))
    m.slab(rect(-2.0, 2.0, 2.0, 3.72).difference(hole), 0.26, ROUGH, z=-0.13, edge=CARVED)
    path = np.column_stack([arch(1.83, 1.53, (0, 2.0), 14), np.full(29, 0.0)])
    m.sweep(path, [(-0.02, -0.02), (-0.02, 0.03), (0.03, 0.06), (0.10, 0.045), (0.13, -0.02)], CARVED, up=(0, 0, 1))
    return m


def edge_pier(wide=0.52):
    m = Mesh()
    d = 0.8
    cut_off = [(-wide / 2, -d), (wide / 2, -d), (wide / 2, -0.09), (wide / 2 - 0.09, 0.0), (-wide / 2 + 0.09, 0.0), (-wide / 2, -0.09)]
    flat = turn(x=-90) # x, y of the outline become x, -z
    grow = lambda q: Polygon([(x, -z) for x, z in cut_off]).buffer(q, join_style=2)
    for low, high, more in ((0, 0.16, 0.07), (0.16, 0.22, 0.045), (0.22, 1.74, 0), (1.74, 1.79, 0.03), (1.79, 1.84, 0.055), (1.84, 2.02, 0.09)):
        m.slab(grow(more).intersection(rect(-1, 0 - more, 1, d)), high - low, CARVED, at=(0, (low + high) / 2, 0), basis=flat)
    return m


def pendant():
    """Hangs where a vault comes down with nothing under it, in front of the elevator."""
    m = Mesh()
    m.lathe([[0, 2.13], [0.04, 2.134], [0.09, 2.15], [0.15, 2.17], [0.17, 2.185], [0.16, 2.2]], (0, 0, 0), CARVED, 16)
    for i in range(8): # Leaves
        a = math.pi * i / 4
        m.ball((0.03, 0.022, 0.035), (0.13 * math.sin(a), 2.168, 0.13 * math.cos(a)), CARVED, 8)
    return m


def corbel():
    m = Mesh()
    m.lathe([[0, 1.62], [0.04, 1.625], [0.06, 1.65], [0.045, 1.68], [0.09, 1.74], [0.16, 1.84], [0.19, 1.88], [0.19, 1.93], [0.21, 1.94], [0.21, 2.02], [0, 2.02]], (0, 0, 0), CARVED, 14)
    return m


def span(long=11.8):
    """A flat stone arch across a room 12 m wide, with its piers."""
    m = Mesh()
    half = long / 2
    hole = Polygon(np.vstack([[(half - 0.32, -1)], arch(half - 0.32, 0.92, (0, 2.45), 16), [(-half + 0.32, -1)]]))
    m.slab(rect(-half, 0, half, 3.72).difference(hole), 0.36, CARVED, edge=CARVED)
    for z in (0.18, -0.18):
        path = np.column_stack([arch(half - 0.32, 0.92, (0, 2.45), 16), np.full(33, z)])
        m.sweep(path, [(0.02, -0.02), (0.02, 0.03), (0.07, 0.05), (0.15, 0.03), (0.17, -0.02)] if z > 0 else [(-0.02, -0.02), (-0.02, 0.03), (-0.07, 0.05), (-0.15, 0.03), (-0.17, -0.02)], CARVED, up=(0, 0, 1 if z > 0 else -1))
    for side in (-1, 1):
        for low, high, more in ((0, 0.2, 0.06), (0.2, 0.26, 0.03), (2.33, 2.38, 0.03), (2.38, 2.47, 0.06)):
            m.box((0.34 + more, high - low, 0.36 + 2 * more), (side * (half - 0.17 - more / 2), (low + high) / 2, 0), CARVED)
    return m


# --- Moldings round a block ------------------------------------------------------------------------

def ring(m, corners, profile, material, at=(0, 0, 0)):
    """A molding round a block. `corners` is its plan, [x, z] in order, and `profile` is [out, y] from bottom to top.
    Every corner is a clean miter."""
    q = np.asarray(corners, float)
    if np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]) < 0:
        q = q[::-1]
    n = len(q)
    out = np.array([[e[1], -e[0]] for e in np.roll(q, -1, 0) - q])
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    miter = np.array([(out[i - 1] + out[i]) / (1 + out[i - 1] @ out[i]) for i in range(n)])
    r = np.asarray(profile, float)
    runs, run = [], [r[0]]
    for i in range(1, len(r)):
        run.append(r[i])
        if i < len(r) - 1:
            u, v = r[i] - r[i - 1], r[i + 1] - r[i]
            if u @ v < 0.8 * np.linalg.norm(u) * np.linalg.norm(v):
                runs.append(run)
                run = [r[i]]
    runs.append(run)
    x, y, z = at
    for i in range(n):
        j = (i + 1) % n
        for run in runs:
            m.grid([[(x + a[0] + s[0] * o, y + h, z + a[1] + s[1] * o) for a, s in ((q[i], miter[i]), (q[j], miter[j]))] for o, h in run], material)


def cap(m, corners, y, material, grow=0.0):
    shape = Polygon(corners).buffer(grow, join_style=2)
    m.slab(affinity.scale(shape, 1, -1, origin=(0, 0)), 0.002, material, at=(0, y - 0.001, 0), basis=turn(x=-90), faces="front")


def block(wide, deep):
    return [(wide / 2, deep / 2), (wide / 2, -deep / 2), (-wide / 2, -deep / 2), (-wide / 2, deep / 2)]


def octagon(across):
    r = across / 2 / math.cos(math.pi / 8)
    return [(r * math.cos(math.pi / 8 + math.pi / 4 * i), r * math.sin(math.pi / 8 + math.pi / 4 * i)) for i in range(8)]


def roll(a, h, out, steps=5):
    """A half round molding, for a profile: from [a, h] and `out` high."""
    return [[a + out * math.sin(math.pi * i / steps), h + out * (1 - math.cos(math.pi * i / steps))] for i in range(steps + 1)]


def hollow(a, h, out, up, steps=5):
    """A quarter hollow that leans outward as it rises."""
    return [[a + out * (1 - math.cos(math.pi / 2 * i / steps)), h + up * math.sin(math.pi / 2 * i / steps)] for i in range(steps + 1)]


def bead(m, shape, r, material, z, inset=0.0):
    """A round molding along the edge of an opening."""
    line = np.array(orient(shape.buffer(-inset).simplify(0.0012)).exterior.coords)[:-1]
    keep = [i for i in range(len(line)) if np.linalg.norm(line[i] - line[i - 1]) > 0.004]
    path = np.column_stack([line[keep], np.full(len(keep), z)])
    m.sweep(path, [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(-math.pi / 6, math.pi * 7 / 6, 5)], material, up=(0, 0, 1), closed=True, sharp=80)


def cross(x, y, size, thin=0.2):
    """A cross with arms that widen toward their ends."""
    a, w, e = size / 2, size * thin / 2, size * thin * 0.95
    arm = Polygon([(-w, 0), (w, 0), (e, a), (-e, a)])
    return affinity.translate(unary_union([affinity.rotate(arm, 90 * i, origin=(0, 0)) for i in range(4)]), x, y)


def cusped(half, spring, rise, sill, at=0.0):
    """An arched panel with two cusps in its head, as in Gothic tracery."""
    hole = opening(half, spring, rise, sill, at, 10)
    k = half * 0.42
    for side in (-1, 1):
        hole = hole.difference(Point(at + side * half * 1.02, spring + rise * 0.24).buffer(k * 0.62, 6))
    return hole.buffer(-0.002).buffer(0.002).simplify(0.001)


# --- The bishops' tombs --------------------------------------------------------------------------------

def chest(tracery):
    """The chest of a table tomb, its feet toward +z. The figure lies on it, and the epitaph goes on its foot."""
    m = Mesh()
    wide, long, top = TOMB["wide"], TOMB["long"], TOMB["top"]
    w, d = wide - 0.20, long - 0.20 # The body
    ring(m, block(w, d), [[0.17, 0], [0.17, 0.085]] + roll(0.13, 0.085, 0.018)[:-1] + [[0.13, 0.121]] + hollow(0.115, 0.121, -0.105, 0.04)[1:] + [[0.01, 0.175], [0.0, 0.175]], CARVED)
    low, high = 0.17, top - 0.125
    ring(m, block(w, d), [[0.0, high - 0.004]] + hollow(0.0, high, 0.07, 0.035) + [[0.075, high + 0.04]] + roll(0.075, high + 0.04, 0.012)[:-1] + [[0.10, high + 0.066], [0.10, top - 0.022], [0.088, top - 0.004], [0.08, top]], CARVED)
    cap(m, block(w, d), top, CARVED, 0.08)
    m.box((w - 0.13, high - low + 0.02, d - 0.13), (0, (low + high) / 2, 0), CARVED)
    middle, tall = (low + high) / 2, high - low
    def side(face, at, basis, beads, extra):
        m.slab(face, 0.065, CARVED, at=at, basis=basis)
        inner = Mesh()
        for shape in beads:
            bead(inner, shape, 0.011, CARVED, 0.034, -0.004)
        for shape, deep, out in extra:
            inner.slab(shape, deep, CARVED, z=out)
        m.placed(inner, at, basis)
    half = d / 2
    whole = rect(-half + 0.004, low, half - 0.004, high)
    for way in (-1, 1): # The long sides
        at, basis = (way * (w / 2 - 0.0325), 0, 0), turn(y=90 * way)
        if tracery:
            beads, extra, face = [], [], whole
            for i in range(3): # Three wheels with a shield in each, and pairs of arches between
                x = (i - 1) * d * 0.345
                wheel = foil(x, middle, tall * 0.44, 4, math.pi / 4, 9)
                beads.append(wheel)
                shield = Polygon([(x - 0.10, middle + 0.115), (x + 0.10, middle + 0.115), (x + 0.10, middle), (x + 0.082, middle - 0.055), (x + 0.045, middle - 0.10), (x, middle - 0.13), (x - 0.045, middle - 0.10), (x - 0.082, middle - 0.055), (x - 0.10, middle)])
                extra += [(shield, 0.03, -0.012), (cross(x, middle + 0.005, 0.15), 0.014, 0.009)]
            for x in (-d * 0.345 / 2, d * 0.345 / 2):
                for dx in (-0.062, 0.062):
                    beads.append(cusped(0.048, high - 0.17, 0.10, low + 0.05, x + dx))
            for x in (-half + 0.075, half - 0.075):
                beads.append(cusped(0.040, high - 0.17, 0.10, low + 0.05, x))
            for shape in beads:
                face = face.difference(shape)
            side(face, at, basis, beads, extra)
        else: # The saints go here: a panel sunk between two buttresses
            hole = rect(-0.815, low + 0.004, 0.815, high - 0.004)
            ends = [cusped(0.06, high - 0.2, 0.12, low + 0.06, x) for x in (-half + 0.13, half - 0.13)]
            face = whole.difference(hole)
            for shape in ends:
                face = face.difference(shape)
            side(face, at, basis, ends, [])
        for x in (-half + 0.02, half - 0.02): # Buttresses at the corners
            for y0, y1, out in ((low, low + 0.12, 0.030), (low + 0.12, high - 0.02, 0.018)):
                m.placed(Mesh().box((0.075, y1 - y0, 0.05), (x, (y0 + y1) / 2, 0.012 + out / 2), CARVED), at, basis)
    end = w / 2
    # The foot: a smooth, sunk field for the words. The head: a cross in a wheel.
    field = rect(-end + 0.10, low + 0.055, end - 0.10, high - 0.055)
    side(rect(-end, low, end, high).difference(field), (0, 0, half - 0.0325), turn(), [field], [(field.buffer(-0.001), 0.03, -0.012)])
    wheel = foil(0, middle, tall * 0.45, 4, math.pi / 4, 9)
    side(rect(-end, low, end, high).difference(wheel), (0, 0, -half + 0.0325), turn(y=180), [wheel], [(cross(0, middle, 0.34), 0.03, -0.01)])
    return m


# --- The altar of Saint Peter ------------------------------------------------------------------------

def altar():
    """A stone altar, its front toward +z. The cloths and the frontal are added by the floor."""
    m = Mesh()
    wide, deep, top = ALTAR["wide"], ALTAR["deep"], ALTAR["top"]
    w, d = wide - 0.16, deep - 0.16
    ring(m, block(w, d), [[0.08, 0], [0.08, 0.07]] + roll(0.055, 0.07, 0.014)[:-1] + [[0.055, 0.098]] + hollow(0.045, 0.098, -0.045, 0.03)[1:], CARVED)
    ring(m, block(w, d), [[0.0, top - 0.17]] + hollow(0.0, top - 0.165, 0.06, 0.05) + [[0.07, top - 0.115], [0.08, top - 0.10], [0.08, top - 0.012], [0.07, top]], CARVED)
    cap(m, block(w, d), top, CARVED, 0.07)
    low, high = 0.12, top - 0.16
    m.box((w - 0.004, high - low, 0.06), (0, (low + high) / 2, -d / 2 + 0.032), CARVED)
    m.box((w - 0.12, high - low + 0.02, d - 0.12), (0, (low + high) / 2, 0), CARVED)
    for long, count, at, basis in ((w, 5, (0, 0, d / 2 - 0.03), turn()), (d, 2, (w / 2 - 0.03, 0, 0), turn(y=90)), (d, 2, (-w / 2 + 0.03, 0, 0), turn(y=-90))):
        trim = 0.004 if long == d else 0
        face, holes = rect(-long / 2 + trim, low, long / 2 - trim, high), []
        step = (long - 0.12) / count
        for i in range(count):
            holes.append(cusped(step / 2 - 0.035, high - 0.25, 0.17, low + 0.06, -long / 2 + 0.06 + step * (i + 0.5)))
            face = face.difference(holes[-1])
        m.slab(face, 0.06, CARVED, at=at, basis=basis)
        edge = Mesh()
        for hole in holes:
            bead(edge, hole, 0.011, CARVED, 0.031, -0.004)
        m.placed(edge, at, basis)
    return m


def cloth():
    """The altar's linen: it hangs a little in front and to the knee at both ends, in soft folds. Two faces thick."""
    m = Mesh()
    wide, deep, top = ALTAR["wide"] + 0.012, ALTAR["deep"] + 0.012, ALTAR["top"] + 0.004
    def wave(a, down, seed): # How far the hanging cloth stands off, which grows as it falls
        return 0.004 + 0.022 * min(down / 0.35, 1.2) * (0.5 + 0.5 * math.sin(a * 17 + seed) * math.cos(a * 7.3 + seed * 2)) if down > 0 else 0.0
    n, k = 45, 8
    z = np.linspace(-deep / 2, deep / 2, 21)
    x = np.linspace(-wide / 2, wide / 2, n)
    m.grid([[(q, top + 0.002, r) for q in (-wide / 2, wide / 2)] for r in (-deep / 2, deep / 2)], LINENS)
    fall = 0.13
    rows = [[(q, top + 0.002 - h, deep / 2 + wave(q, h * 2, 1.0)) for q in x] for h in np.linspace(0, fall, 5)]
    m.grid(rows, LINENS)
    m.grid(rows, LINENS, flip=True)
    for side in (-1, 1):
        rows = [[(side * (wide / 2 + wave(q, h, 3.0 + side)), top + 0.002 - h, q) for q in z] for h in np.linspace(0, 0.52, k)]
        m.grid(rows, LINENS, flip=side > 0)
        m.grid(rows, LINENS, flip=side < 0)
        flat = side * (wide / 2 + 0.030)
        m.slab(cross(0, top - 0.36, 0.13), 0.004, GILDED, at=(flat, 0, 0), basis=turn(y=90 * side))
    lace = [] # A border of small points along the front
    count = 48
    for i in range(count):
        a = -wide / 2 + wide * (i + 0.5) / count
        lace.append(Point(a, top - fall + 0.002).buffer(wide / count * 0.46, 3).difference(Point(a, top - fall - 0.003).buffer(0.0065, 2)))
    m.slab(unary_union(lace), 0.003, LINENS, z=deep / 2 + 0.015)
    return m




# --- Saint Peter's niche ------------------------------------------------------------------------------

def niche():
    """Against a wall at z = 0: a pedestal, a blue panel behind the figure, and a gabled frame."""
    m = Mesh()
    base = [(0.33, 0.0), (0.33, 0.40), (0.20, 0.53), (-0.20, 0.53), (-0.33, 0.40), (-0.33, 0.0)]
    top = NICHE_TOP
    ring(m, base, [[0.10, 0], [0.10, 0.12]] + roll(0.06, 0.12, 0.02)[:-1] + [[0.06, 0.16]] + hollow(0.05, 0.16, -0.05, 0.05)[1:] + [[0, 0.22], [0, top - 0.17]] + hollow(0.0, top - 0.17, 0.06, 0.06)[1:] + roll(0.06, top - 0.11, 0.014)[1:-1] + [[0.06, top - 0.08], [0.08, top - 0.075], [0.08, top - 0.01], [0.07, top]], CARVED)
    cap(m, base, top, CARVED, 0.07)
    panel = cusped(0.17, 0.62, 0.22, 0.32)
    bead(m, panel, 0.013, CARVED, 0.532)
    m.slab(cross(0, 0.56, 0.22), 0.024, CARVED, z=0.535)
    half, spring, rise = 0.60, 2.10, 0.92
    hole = opening(half, spring, rise, top - 0.55, 0, 14)
    m.slab(hole, 0.02, BLUE, z=0.02, faces="front")
    path = np.column_stack([np.vstack([[(half, top - 0.55)], arch(half, rise, (0, spring), 14), [(-half, top - 0.55)]]), np.zeros(31)])
    m.sweep(path, [(-0.02, 0.0), (-0.02, 0.05), (0.0, 0.065), (0.02, 0.05), (0.03, 0.05), (0.05, 0.10), (0.085, 0.115), (0.12, 0.09), (0.14, 0.05), (0.14, 0.0)], CARVED, up=(0, 0, 1), sharp=50)
    line = np.column_stack([np.vstack([[(half - 0.05, top - 0.3)], arch(half - 0.05, rise - 0.06, (0, spring), 14), [(-half + 0.05, top - 0.3)]]), np.full(31, 0.032)])
    m.sweep(line, [(-0.008, 0), (-0.008, 0.006), (0.008, 0.006), (0.008, 0)], GILDED, up=(0, 0, 1))
    for side in (-1, 1): # What the frame stands on
        m.lathe([[0.0, 0.0], [0.03, 0.02], [0.05, 0.06], [0.09, 0.12], [0.10, 0.15], [0.10, 0.18]], (side * (half + 0.06), top - 0.73, 0.0), CARVED, 14)
        m.box((0.22, 0.05, 0.13), (side * (half + 0.06), top - 0.53, 0.065), CARVED)
    dice = [(x, y) for y in np.arange(top - 0.2, 3.0, 0.21) for x in np.arange(-0.42, 0.5, 0.21)]
    for i, (x, y) in enumerate(dice): # Gold crosses scattered on the blue
        x += 0.105 * (round((y - top + 0.2) / 0.21) % 2)
        if hole.buffer(-0.11).contains(Point(x, y)):
            m.slab(cross(x, y, 0.05, 0.16), 0.003, GILDED, z=0.0315, faces="front")
    return m


NICHE_TOP = 1.16


# --- The font -------------------------------------------------------------------------------------------

def font():
    m = Mesh()
    across, top = FONT["across"], FONT["top"]
    ring(m, octagon(1.5), [[0, 0], [0, 0.055], [-0.015, 0.07]], CARVED)
    cap(m, octagon(1.5), 0.07, CARVED, -0.015)
    stem = octagon(0.52)
    ring(m, stem, [[0.17, 0.07], [0.17, 0.17]] + roll(0.12, 0.17, 0.02)[:-1] + [[0.12, 0.21]] + hollow(0.10, 0.21, -0.09, 0.06)[1:] + [[0, 0.275], [0, 0.55]], CARVED)
    for x, z in stem: # A small shaft at every corner
        m.lathe([[0.034, 0.27], [0.034, 0.29], [0.024, 0.305], [0.024, 0.50], [0.034, 0.515], [0.040, 0.55]], (x * 0.985, 0, z * 0.985), CARVED, 10)
    bowl = octagon(across - 0.07)
    lift = (across - 0.07 - 0.52) / 2
    ring(m, stem, [[0, 0.54]] + hollow(0.0, 0.54, lift, 0.12, 7), CARVED)
    ring(m, bowl, [[0, 0.655], [0.012, 0.66], [0.012, 0.685], [-0.03, 0.69], [-0.03, top - 0.085], [0.012, top - 0.08], [0.012, top - 0.06]] + roll(0.012, top - 0.06, 0.012)[:-1] + [[0.035, top - 0.034], [0.035, top - 0.008], [0.027, top]], CARVED)
    side = (across - 0.07) * math.tan(math.pi / 8)
    low, high = 0.688, top - 0.083
    for i in range(8): # A panel on each side: a cross, a shell, a cross, a dove's place is left to the shell
        a = 360 / 8 * i
        middle = (low + high) / 2
        wheel = foil(0, middle, (high - low) * 0.46, 4, math.pi / 4, 8)
        own = Mesh()
        own.slab(rect(-side / 2 + 0.004, low, side / 2 - 0.004, high).difference(wheel), 0.03, CARVED, z=-0.015)
        bead(own, wheel, 0.008, CARVED, 0.0)
        if i % 2 == 0:
            own.slab(cross(0, middle, 0.17), 0.022, CARVED, z=-0.018)
        else: # A scallop: ribs that spread from its hinge
            for k in range(9):
                t = math.radians(-64 + 16 * k)
                far = 0.112 - 0.016 * abs(k - 4) / 4
                own.tube([(0.004 * (k - 4), middle - 0.052, -0.026), (0.6 * far * math.sin(t), middle - 0.052 + 0.6 * far * math.cos(t), -0.012), (far * math.sin(t), middle - 0.052 + far * math.cos(t), -0.024)], [0.004, 0.0085, 0.010], CARVED, 6)
            own.box((0.07, 0.018, 0.016), (0, middle - 0.056, -0.022), CARVED)
        m.placed(own, tuple(((across - 0.07) / 2) * q for q in (math.sin(math.radians(a)), 0, math.cos(math.radians(a)))), turn(y=a))
    # The rim, and the bowl lined with lead
    rim = Polygon(octagon(across - 0.07 + 0.054)).difference(Point(0, 0).buffer(FONT["bowl"], 16))
    m.slab(rim, 0.002, CARVED, at=(0, top - 0.001, 0), basis=turn(x=-90), faces="front")
    r = FONT["bowl"]
    m.lathe([[r, top], [r - 0.012, top - 0.012], [r - 0.015, top - 0.14], [r * 0.80, top - 0.24], [r * 0.4, top - 0.275], [0.02, top - 0.28]], (0, 0, 0), "cathedral_lead", 32)
    return m


def cover():
    """The font's oak cover: a low spire with eight ribs. y = 0 is where it rests on the rim."""
    m = Mesh()
    across = FONT["across"] - 0.05
    o = octagon(across)
    ring(m, o, [[-0.10, 0], [0, 0], [0, 0.03]] + roll(-0.012, 0.03, 0.012)[:-1] + [[-0.012, 0.055], [-0.02, 0.058], [-0.02, 0.19]] + hollow(-0.02, 0.19, 0.03, 0.025)[1:] + [[0.012, 0.218], [0.012, 0.245], [-0.03, 0.262]], OAK_LOOSE)
    side = across * math.tan(math.pi / 8)
    for i in range(8):
        a = math.radians(45 * i)
        own = Mesh()
        for x in (-side / 4, side / 4): # Small arches round the drum
            hole = opening(0.055, 0.135, 0.045, 0.075, x, 6)
            bead(own, hole, 0.006, OAK_LOOSE, 0.0)
        m.placed(own, ((across / 2 - 0.018) * math.sin(a), 0, (across / 2 - 0.018) * math.cos(a)), turn(y=45 * i))
    # The spire, curving in like a bell
    t = np.linspace(0, 1, 12)
    tall = FONT["spire"]
    out = lambda q: (across / 2 - 0.03) * ((1 - q) ** 1.55 * 0.97 + 0.03)
    for i in range(8):
        a, b = math.pi / 8 + math.pi / 4 * i, math.pi / 8 + math.pi / 4 * (i + 1)
        c = 1 / math.cos(math.pi / 8)
        m.grid([[(out(q) * c * math.cos(k), 0.258 + tall * q, out(q) * c * math.sin(k)) for k in (b, a)] for q in t], OAK_LOOSE, flip=False)
        rib = [(out(q) * c * math.cos(a), 0.258 + tall * q, out(q) * c * math.sin(a)) for q in t]
        m.tube(rib, [0.013 - 0.006 * q for q in t], OAK_LOOSE, 6)
        for q in (0.12, 0.26, 0.42, 0.60, 0.78): # Crockets
            x, y, z = out(q) * c * math.cos(a), 0.258 + tall * q, out(q) * c * math.sin(a)
            k = 1 - 0.45 * q
            w = np.array([math.cos(a), 0, math.sin(a)])
            m.tube([np.array([x, y - 0.01, z]), np.array([x, y + 0.012 * k, z]) + w * 0.026 * k, np.array([x, y + 0.036 * k, z]) + w * 0.034 * k, np.array([x, y + 0.042 * k, z]) + w * 0.018 * k], [0.010 * k, 0.012 * k, 0.010 * k, 0.005 * k], OAK_LOOSE, 6)
    y = 0.258 + tall
    m.lathe([[0.016, -0.02], [0.03, 0.0], [0.036, 0.018], [0.03, 0.036], [0.014, 0.05], [0.014, 0.07]], (0, y, 0), GILDED, 14)
    m.slab(cross(0, y + 0.155, 0.19, 0.17), 0.016, GILDED)
    m.lathe([[0.022, 0], [0.022, 0.012], [0, 0.03]], (0, y + 0.245, 0), GILDED, 10)
    return m


def shelf_bracket():
    m = Mesh()
    m.slab(Polygon([(0, 0), (0.05, 0.0), (0.07, 0.05), (0.14, 0.12), (0.20, 0.16), (0.21, 0.22), (0, 0.22)]), 0.07, CARVED, basis=turn(y=-90))
    return m


def basin():
    """A stone basin on the wall, under an arch, for the baptistery's tap. The wall is at z = 0."""
    m = Mesh()
    hole = opening(0.36, 1.45, 0.42, 0.98, 0, 12)
    path = np.column_stack([np.vstack([[(0.36, 0.95)], arch(0.36, 0.42, (0, 1.45), 12), [(-0.36, 0.95)]]), np.zeros(27)])
    m.sweep(path, [(-0.015, 0), (-0.015, 0.04), (0.01, 0.055), (0.03, 0.04), (0.05, 0.075), (0.085, 0.075), (0.10, 0.04), (0.10, 0)], CARVED, up=(0, 0, 1), sharp=50)
    # The back goes down into the bowl, so that the wall's rough stones don't show inside it.
    inner = [(0.31, 0.945), (0.295, 0.93), (0.27, 0.85), (0.18, 0.80), (0.0, 0.785)]
    bowl = Polygon([(r * 1.05, y) for r, y in inner] + [(-r * 1.05, y) for r, y in inner[-2::-1]] + [(-0.325, 0.985), (0.325, 0.985)])
    m.slab(hole.union(bowl), 0.012, "cathedral_ashlar", z=0.006, faces="front")
    # Half a bowl standing out from the wall, on a tapering foot
    t = np.linspace(-math.pi / 2, math.pi / 2, 25)
    prof = [[0.05, 0.50], [0.07, 0.52], [0.09, 0.56], [0.075, 0.60], [0.14, 0.66], [0.25, 0.73], [0.33, 0.80], [0.36, 0.86], [0.375, 0.87], [0.375, 0.93], [0.36, 0.945], [0.31, 0.945], [0.295, 0.93], [0.27, 0.85], [0.18, 0.80], [0.0, 0.785]]
    def turned(run):
        m.grid([[(r * math.sin(a) * 1.05, y, r * math.cos(a) * 0.92) for a in t] for r, y in run], CARVED, flip=True)
    turned(prof[:4]), turned(prof[3:8]), turned(prof[7:9]), turned(prof[8:10]), turned(prof[9:11]), turned(prof[10:12]), turned(prof[11:13]), turned(prof[12:])
    for i in range(-3, 4): # Ribs under the bowl
        a = math.pi / 2 * i / 3.4
        m.tube([(r * math.sin(a) * 1.05, y, r * math.cos(a) * 0.92) for r, y in ((0.10, 0.625), (0.20, 0.692), (0.30, 0.765), (0.355, 0.845))], [0.010, 0.014, 0.015, 0.010], CARVED, 6)
    return m


def frame(name):
    """A mitered frame for a picture whose middle is the origin, against a wall at z = 0."""
    w, h, kind = PICTURES[name]
    m = Mesh()
    flat = turn(x=90) # The ring's height becomes how far it stands off the wall.
    def add(wide, high, profile, material):
        own = Mesh()
        ring(own, block(wide, high), profile, material)
        m.placed(own, basis=flat)
    if kind == "gilt":
        add(w - 0.012, h - 0.012, [[0.105, 0], [0.105, 0.030], [0.098, 0.042], [0.088, 0.050], [0.078, 0.052], [0.068, 0.049], [0.060, 0.042], [0.055, 0.040], [0.046, 0.032], [0.036, 0.028], [0.024, 0.029], [0.018, 0.034], [0.012, 0.036], [0.006, 0.034], [0.0, 0.028], [0.0, 0.0]], GILDED)
        for side in (-1, 1): # A small boss at each corner
            for up in (-1, 1):
                m.ball((0.024, 0.024, 0.014), (side * (w / 2 + 0.073), up * (h / 2 + 0.073), 0.052), GILDED, 12)
    else:
        add(w + 0.10, h + 0.10, [[0.042, 0], [0.042, 0.024], [0.034, 0.032], [0.022, 0.034], [0.012, 0.028], [0.006, 0.026], [0.0, 0.020], [0.0, 0.0]], FRAME_DARK)
        m.slab(rect(-w / 2 - 0.055, -h / 2 - 0.055, w / 2 + 0.055, h / 2 + 0.055).difference(rect(-w / 2 + 0.003, -h / 2 + 0.003, w / 2 - 0.003, h / 2 - 0.003)), 0.003, LINENS, z=0.0245)
    return m


PARTS = {
    **{f"frame_{name}": (lambda name=name: frame(name), 3) for name in PICTURES},
    "edge": (edge, 2), "edge_pier": (edge_pier, 2), "edge_half": (lambda: edge_pier(0.42), 2), "pendant": (pendant, 3), "corbel": (corbel, 3), "span": (span, 2),
    "tomb_tracery": (lambda: chest(True), 2), "tomb_saints": (lambda: chest(False), 2), "altar": (altar, 2), "altar_cloth": (cloth, 3), "niche": (niche, 2),
    "font": (font, 2), "font_cover": (cover, 3), "bracket": (shelf_bracket, 3), "basin": (basin, 2),
}


def materials():
    for name, color, rough in ((LINENS, (0.80, 0.77, 0.69), 0.95),):
        (ROOT / "art/materials" / f"{name}.tres").write_text(f'[gd_resource type="StandardMaterial3D" format=3]\n\n[resource]\nresource_name = "{name}"\nalbedo_color = Color({color[0]}, {color[1]}, {color[2]}, 1)\nroughness = {rough}\n')


if __name__ == "__main__":
    materials()
    for name, (make, bake) in PARTS.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            write(name, {name: make()}, bake=bake, folder="cathedral_crypt")
