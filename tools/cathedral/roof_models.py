#!/usr/bin/env python3
"""Cuts the timbers of the cathedral's roof, the treadwheel, the bosses, the niche and the roof walk's cross.

  python3 tools/cathedral/roof_models.py [NAME...]     Writes art/models/cathedral/roof_<name>.glb

The attic is 10.1 m across and its ridge is over its own middle line. A truss stands at x = 0 and spans z,
with y = 0 on the attic's floor. `--look FILE` draws a sheet to check them by.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "floors")]
from cathedral_kit import *
from mesh import *
from roof_reliefs import DESIGNS, SIZE, finished

OAK, CARVED, ASHLAR = "cathedral_oak", "cathedral_carved", "cathedral_ashlar"
EAVES, RIDGE = 3.5, 5.36 # The underside of the boards at the walls and at the ridge
TIE = 3.36 # The middle of the tie beam


def timber(m, a, b, w=0.2, h=0.24, up=(0, 1, 0), material=OAK, chamfer=0.022):
    """A squared beam from a to b with its edges taken off: `w` across and `h` along up."""
    x, y, c = w / 2, h / 2, min(chamfer, w / 4, h / 4)
    a, b = np.asarray(a, float), np.asarray(b, float)
    along = (b - a) / np.linalg.norm(b - a)
    up = (1, 0, 0) if abs(along @ np.asarray(up, float)) > 0.95 else up
    m.sweep([a, b], [(-x + c, -y), (x - c, -y), (x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c)], material, up=up, caps=True)


def bent(m, a, b, bow, w=0.16, h=0.2, up=(1, 0, 0), n=6):
    """A curved brace, bowed by `bow` meters toward the side its `bow` vector points to."""
    a, b, bow = (np.asarray(q, float) for q in (a, b, bow))
    t = np.linspace(0, 1, n + 1)[:, None]
    path = a + (b - a) * t + bow * 4 * t * (1 - t)
    x, y = w / 2, h / 2
    m.sweep(path, [(-y, -x), (y, -x), (y, x), (-y, x)], OAK, up=up, caps=True)


def pegs(m, at, count=2, step=(0, 0.1, 0), depth=0.13):
    for i in range(count):
        p = np.asarray(at, float) + np.asarray(step, float) * i
        for s in (-1, 1):
            m.lathe([[0.016, 0], [0.013, 0.03], [0, 0.03]], (p[0] + s * depth, p[1], p[2]), "cathedral_roof_rope", 6, basis=turn(z=-90 * s))


def height(z, half):
    return RIDGE - (RIDGE - EAVES) * abs(z) / half


def truss(half, posts):
    """A crown-post truss. `posts` are the z of posts on the floor."""
    m = Mesh()
    end = half - 0.06
    timber(m, (0, TIE, -end), (0, TIE, end), 0.26, 0.32)
    under = lambda z: height(z, half) - 0.2 # Where the rafters' middles run.
    for s in (-1, 1):
        timber(m, (0, under(end) - 0.02, s * end), (0, under(0), 0), 0.22, 0.24)
        bent(m, (0, TIE + 0.16, s * half * 0.62), (0, under(half * 0.3) - 0.1, s * half * 0.3), (0, 0.1, 0), 0.14, 0.17) # Struts
        bent(m, (0, TIE + 0.2, s * 0.12), (0, 4.86, s * 0.95), (0, 0.0, s * 0.12), 0.13, 0.15)
        bent(m, (0, TIE + 0.55, 0.0 + s * 0.02), (s * 1.1, under(0) - 0.06, 0), (s * 0.14, -0.05, 0), 0.13, 0.15, up=(0, 0, 1)) # To the ridge piece
        pegs(m, (0, TIE - 0.05, s * half * 0.62), 2, (0, 0.1, 0), 0.13)
        pegs(m, (0, TIE - 0.05, s * 0.05), 2, (0, 0.1, 0), 0.13)
    timber(m, (0, 4.62, -1.9), (0, 4.62, 1.9), 0.18, 0.2) # The collar
    timber(m, (0, TIE + 0.14, 0), (0, under(0) - 0.05, 0), 0.24, 0.24)
    m.lathe([[0.17, 0], [0.17, 0.1], [0.13, 0.15], [0.125, 0.24]], (0, TIE + 0.16, 0), OAK, 8, turned=22.5) # The crown post's turned foot
    m.lathe([[0.125, 0], [0.17, 0.06], [0.17, 0.14]], (0, 4.36, 0), OAK, 8, turned=22.5)
    for z in posts:
        timber(m, (0, 0.0, z), (0, TIE - 0.15, z), 0.24, 0.24, up=(0, 0, 1))
        timber(m, (0, 0.0, z), (0, 0.18, z), 0.32, 0.32, up=(0, 0, 1))
        timber(m, (0, TIE - 0.24, z - 0.34), (0, TIE - 0.24, z + 0.34), 0.24, 0.17) if abs(z) < half - 0.5 else None
        for s in (-1, 1):
            if abs(z + s * 0.95) < half:
                bent(m, (0, 2.3, z + s * 0.1), (0, TIE - 0.15, z + s * 0.95), (0, -0.06, s * 0.13), 0.15, 0.18)
            bent(m, (s * 0.1, 2.3, z), (s * 0.95, TIE - 0.13, z), (s * 0.13, -0.06, 0), 0.13, 0.16, up=(0, 0, 1))
        pegs(m, (0, 2.36, z), 2, (0, 0.1, 0), 0.12)
    return m


def roof(long, half, posts, gable=True):
    """Boards, common rafters and purlins for the whole length, along x."""
    m = Mesh()
    for s in (-1, 1):
        a, b = np.array([0, EAVES, s * half]), np.array([0, RIDGE, 0])
        m.grid([[(-long / 2, *a[1:]), (long / 2, *a[1:])], [(-long / 2, *b[1:]), (long / 2, *b[1:])]], "cathedral_boards", flip=s < 0)
        count = round(long / 0.62)
        for i in range(count):
            x = -long / 2 + long * (i + 0.5) / count
            timber(m, (x, EAVES - 0.055, s * (half - 0.02)), (x, RIDGE - 0.055, 0), 0.1, 0.11, chamfer=0.0)
        for k in (0.36, 0.7):
            z = half * k
            timber(m, (-long / 2, height(z, half) - 0.17, s * z), (long / 2, height(z, half) - 0.17, s * z), 0.16, 0.16)
        timber(m, (-long / 2, EAVES - 0.1, s * (half - 0.1)), (long / 2, EAVES - 0.1, s * (half - 0.1)), 0.2, 0.2) # The wall plate
    timber(m, (-long / 2, RIDGE - 0.2, 0), (long / 2, RIDGE - 0.2, 0), 0.14, 0.26)
    for z in posts: # Arcade plates, over the posts
        timber(m, (-long / 2, TIE - 0.02, z), (long / 2, TIE - 0.02, z), 0.2, 0.2)
    return m


def wheel():
    """The treadwheel, about its axle, which runs along z. People walk inside it."""
    m = Mesh()
    r, wide, sides = 2.15, 1.16, 24
    ring = [(r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, math.tau, sides, endpoint=False)]
    rim = Polygon(ring).difference(Polygon([(x * 0.905, y * 0.905) for x, y in ring]))
    for s in (-1, 1):
        m.slab(rim, 0.07, "cathedral_oak_loose", at=(0, 0, s * wide / 2))
        for k in range(4): # Two pairs of clasp arms on each side, that grip the axle between them.
            b = turn(z=45 * k + 11.25)
            for off in (-0.15, 0.15) if k % 2 == 0 else ():
                timber_loose(m, b @ [-r * 0.93, off, s * (wide / 2 + 0.06)], b @ [r * 0.93, off, s * (wide / 2 + 0.06)], 0.07, 0.11)
        for i in range(sides):
            a = math.tau * (i + 0.5) / sides
            m.lathe([[0.02, 0], [0.018, 0.025], [0, 0.025]], (r * 0.95 * math.cos(a), r * 0.95 * math.sin(a), s * (wide / 2 + 0.035)), "cathedral_iron", 6, basis=turn(x=90 * s))
    for i in range(sides): # The treads, with gaps to see out by.
        a = math.tau * (i + 0.5) / sides
        b = turn(z=math.degrees(a))
        m.box((0.045, 0.37, wide - 0.07), b @ [r * 0.945, 0, 0], "cathedral_roof_boards", b)
        m.box((0.035, 0.055, wide - 0.07), b @ [r * 0.915, 0.0, 0], "cathedral_oak_loose", b)
    m.lathe([[0, -1.56], [0.13, -1.56], [0.13, 1.56], [0, 1.56]], (0, 0, 0), "cathedral_oak_loose", 8, basis=turn(x=90), turned=22.5)
    m.lathe([[0.13, 0.72], [0.25, 0.72], [0.25, 0.76], [0.19, 0.78], [0.19, 1.26], [0.25, 1.28], [0.25, 1.32], [0.13, 1.32]], (0, 0, 0), "cathedral_oak_loose", 16, basis=turn(x=90)) # The drum
    for k in range(9):
        c = np.array([(0.2 * math.cos(t), 0.2 * math.sin(t), 0.81 + (k + t / math.tau) * 0.046) for t in np.linspace(0, math.tau, 15)])
        m.tube(c, 0.022, "cathedral_roof_rope", 5, caps=False)
    return m


def timber_loose(m, a, b, w, h):
    before = m.parts.pop(OAK, [])
    timber(m, a, b, w, h, up=(0, 0, 1), chamfer=0.012)
    m.parts.setdefault("cathedral_oak_loose", []).extend(m.parts.pop(OAK))
    if before:
        m.parts[OAK] = before


def boss(design=None):
    """A roof boss face up on y = 0: a drum with a molded edge, and one of the mason's designs on its dome."""
    m = Mesh()
    r = 0.34
    m.lathe([[r * 0.86, 0], [r * 0.86, 0.1], [r * 0.94, 0.13], [r * 1.02, 0.16], [r * 1.02, 0.2], [r * 0.95, 0.225], [r * 0.9, 0.215]], (0, 0, 0), CARVED, 36)
    for i in range(8): # Stumps of the ribs it will hold.
        if i % 2 == 0:
            b = turn(y=45 * i + 45)
            m.box((0.17, 0.15, 0.2), b @ [0, 0.08, r * 0.98], CARVED, b)
    relief = np.zeros((SIZE, SIZE)) if design is None else finished(DESIGNS[design][0]) - 0.42
    dome(m, relief, r * 0.9, 0.215, 0.055, 0.12)
    return m


def dome(m, relief, r, base, rise, deep, rings=31, sides=92):
    """A design's heights over a shallow dome, face up."""
    rows = []
    for t in np.linspace(0.0, 1, rings) ** 0.9:
        a = np.linspace(0, math.tau, sides, endpoint=False)
        x, y = t * 0.93 * np.sin(a), -t * 0.93 * np.cos(a)
        i, j = np.clip((1 - y) / 2 * SIZE - 0.5, 0, SIZE - 1.001), np.clip((x + 1) / 2 * SIZE - 0.5, 0, SIZE - 1.001)
        i0, j0 = i.astype(int), j.astype(int)
        fi, fj = i - i0, j - j0
        h = relief[i0, j0] * (1 - fi) * (1 - fj) + relief[i0 + 1, j0] * fi * (1 - fj) + relief[i0, j0 + 1] * (1 - fi) * fj + relief[i0 + 1, j0 + 1] * fi * fj
        fade = np.clip((1 - t) / 0.08, 0, 1)
        rows.append(np.stack([x / 0.93 * r, base + rise * (1 - t * t) + h * deep * fade, -y / 0.93 * r], 1))
    m.grid(rows, CARVED, closed=True, flip=np.cross(rows[3][0] - rows[2][0], rows[2][1] - rows[2][0])[1] < 0)


def niche():
    """The empty niche on the roof walk, against a wall at z = 0: a shelf on a corbel, two slim shafts and a canopy."""
    m = Mesh()
    back = opening(0.32, 1.72, 0.44, 0.98)
    m.slab(rect(-0.47, 0.92, 0.47, 2.5).difference(back), 0.1, ASHLAR, z=0.05, edge=CARVED)
    m.slab(back, 0.02, CARVED, z=0.012, faces="front")
    m.lathe([[0.03, 0.44], [0.07, 0.5], [0.05, 0.54], [0.16, 0.68], [0.3, 0.84], [0.34, 0.86]], (0, 0, 0.04), CARVED, 8, turned=22.5)
    m.slab(Polygon([(0, 0.84), (0.24, 0.84), (0.3, 0.87), (0.36, 0.925), (0.36, 0.96), (0, 0.96)]), 1.0, CARVED, basis=np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0.0]]))
    for s in (-1, 1):
        m.lathe([[0.055, 0.96], [0.055, 1.02], [0.038, 1.05], [0.034, 1.64], [0.05, 1.67], [0.06, 1.72], [0, 1.72]], (s * 0.385, 0, 0.17), CARVED, 10)
        m.lathe([[0.06, 1.72], [0.06, 2.0], [0.075, 2.02], [0.05, 2.06], [0.008, 2.42], [0, 2.42]], (s * 0.385, 0, 0.17), CARVED, 4, turned=45)
    hood = Polygon(np.vstack([[(0.42, 1.72), (0, 2.62), (-0.42, 1.72)], (arch(0.32, 0.44, (0, 1.72)) * 1.0)[::-1]]))
    m.slab(hood.difference(foil(0, 2.33, 0.07, 3, math.pi / 2, 5)), 0.09, CARVED, z=0.19)
    path = np.array([(-0.46, 1.68, 0.19), (0, 2.66, 0.19), (0.46, 1.68, 0.19)])
    m.sweep(path, [(-0.09, -0.02), (-0.09, 0.03), (0, 0.055), (0.07, 0.03), (0.07, -0.02)], CARVED, up=[(-0.9, 0.42, 0), (0, 1, 0), (0.9, 0.42, 0)])
    for s in (-1, 1): # Leaves up the gable
        for k in range(5):
            t = 0.12 + k * 0.17
            crocket(m, (s * (0.475 - 0.46 * t), 1.68 + 0.98 * t, 0.2), math.pi / 2 - s * 0.95, s, 0.1)
    m.slab(Polygon([(0.42, 0), (0, 0.9), (-0.42, 0)]), 0.12, ASHLAR, at=(0, 1.74, 0.09), faces="none")
    m.lathe([[0.03, 0], [0.028, 0.05], [0.045, 0.06], [0.045, 0.075], [0.028, 0.085], [0.024, 0.13], [0, 0.13]], (0, 2.64, 0.19), CARVED, 8)
    for s in (-1, 1): # The finial's four leaves
        crocket(m, (0, 2.75, 0.19), math.pi / 2 - s * 0.5, s, 0.12)
        crocket(m, (0, 2.75, 0.19), math.pi / 2 - 0.5, 1, 0.12, turn(y=90 * s))
    m.lathe([[0.024, 0], [0.034, 0.05], [0.02, 0.09], [0, 0.11]], (0, 2.76, 0.19), CARVED, 8)
    return m


def crocket(m, at, angle, side, long, basis=None):
    """A leaf that grows out of a gable's edge along `angle` and curls over at its end."""
    n, sides = 9, 7
    basis = np.eye(3) if basis is None else basis
    rows, spot, way = [], np.zeros(2), angle
    for i in range(n + 1):
        t = i / n
        d = np.array([math.cos(way), math.sin(way)])
        up = np.array([-d[1], d[0]])
        wide = long * np.interp(t, [0, 0.3, 0.55, 0.8, 1], [0.3, 0.42, 0.72, 0.6, 0.2])
        thick = long * np.interp(t, [0, 0.4, 0.8, 1], [0.24, 0.17, 0.22, 0.1])
        ring = []
        for k in range(sides):
            a = math.tau * k / sides
            lobe = 1.0 - 0.28 * (abs(math.sin(a)) > 0.9) * (i % 3 == 1) # The edge is cut into lobes
            q = spot + up * math.cos(a) * thick * (1 if math.cos(a) * side < 0 else 0.6)
            ring.append(np.asarray(at, float) + basis @ [q[0], q[1], math.sin(a) * wide * lobe])
        rows.append(ring)
        spot = spot + d * long / n * 1.15
        way += side * np.interp(t, [0, 0.45, 1], [0.0, 0.22, 0.5])
    rows.append([np.mean(rows[-1], axis=0)] * sides)
    grid = np.array(rows)
    out = np.cross(grid[1][0] - grid[0][0], grid[0][1] - grid[0][0]) @ (grid[0][0] - grid[0].mean(0))
    m.grid(grid, CARVED, closed=True, flip=out < 0)


def cross():
    """The stone cross at the end of the roof walk, 3.4 m high: steps, a shaft, and arms that end in three leaves.
    The Lamb is on the front of its middle, toward +z, and the first letters of Christ on the back."""
    m = Mesh()
    y = 0.0
    for r, h in ((0.78, 0.17), (0.6, 0.17), (0.43, 0.16)): # Three steps with a rounded nosing
        m.lathe([[r - 0.03, 0], [r - 0.03, h - 0.06], [r, h - 0.045], [r, h - 0.015], [r - 0.015, h], [0.2, h]], (0, y, 0), CARVED, 8, turned=22.5)
        y += h
    m.lathe([[0.31, 0], [0.31, 0.16], [0.27, 0.2], [0.285, 0.23], [0.27, 0.27], [0.215, 0.3], [0.215, 0.33], [0.16, 0.38], [0.12, 1.3], [0.15, 1.32], [0.165, 1.35], [0.15, 1.38], [0.125, 1.39], [0.13, 1.44], [0.2, 1.52], [0.22, 1.53], [0.22, 1.58], [0, 1.58]], (0, y, 0), CARVED, 8, turned=22.5)
    for k in range(4): # Leaves under the capital
        crocket(m, turn(y=90 * k + 45) @ [0.12, y + 1.4, 0], math.pi / 2 - 0.35, 1, 0.13, turn(y=90 * k + 45))
    y += 1.56
    middle, reach, half = y + 0.62, 0.4, 0.085
    parts = [Point(0, 0).buffer(0.235, 8), rect(-half * 0.9, -0.62, half * 0.9, 0)]
    for k in range(4):
        d = np.array([math.cos(k * math.pi / 2), math.sin(k * math.pi / 2)])
        side = np.array([-d[1], d[0]])
        arm = [d * 0.1 + side * 0.105, d * 0.27 + side * half, d * reach + side * half, d * reach - side * half, d * 0.27 - side * half, d * 0.1 - side * 0.105]
        parts.append(Polygon(arm))
        if k != 3:
            parts += [Point(*(d * (reach + 0.12))).buffer(0.088, 5), *[Point(*(d * (reach + 0.015) + side * s * 0.1)).buffer(0.08, 5) for s in (-1, 1)]]
    shape = unary_union(parts)
    for depth, inset in ((0.17, 0.0), (0.205, 0.014), (0.225, 0.026)):
        m.slab(shape.buffer(-inset, 3), depth, CARVED, at=(0, middle, 0))
    panel = shape.buffer(-0.052, 3)
    m.slab(panel.difference(panel.buffer(-0.016, 3)).difference(Point(0, 0).buffer(0.2)), 0.245, CARVED, at=(0, middle, 0)) # A roll that follows the edge
    for s, design in ((1, "lamb"), (-1, "chirho")):
        m.placed(relief_disc(design, 0.2), (0, middle, s * 0.105), turn(x=90) if s > 0 else turn(y=180) @ turn(x=90))
    return m


def relief_disc(design, r):
    """A round with a molded rim and a design on it, face up on y = 0."""
    m = Mesh()
    m.lathe([[r * 1.06, 0], [r * 1.06, 0.03], [r * 1.0, 0.045], [r * 0.93, 0.03]], (0, 0, 0), CARVED, 40)
    dome(m, finished(DESIGNS[design][0]) - 0.42, r * 0.94, 0.022, 0.01, 0.075, 23, 64)
    return m


def trough():
    """A stone basin on the roof walk, below the gargoyle's mouth, with a lead lining."""
    m = Mesh()
    outer = [(-0.42, 0), (0.42, 0), (0.42, 0.34), (0.28, 0.5), (-0.28, 0.5), (-0.42, 0.34)]
    flat = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0.0]])
    shape = Polygon(outer)
    m.slab(shape.difference(shape.buffer(-0.075)), 0.34, CARVED, at=(0, 0.21, 0.5), basis=flat)
    m.slab(shape.buffer(0.02).difference(shape.buffer(-0.085)), 0.05, CARVED, at=(0, 0.385, 0.51), basis=flat)
    m.slab(shape, 0.05, CARVED, at=(0, 0.025, 0.5), basis=flat)
    m.slab(shape.buffer(-0.075), 0.02, "cathedral_lead", at=(0, 0.06, 0.5), basis=flat)
    return m


HUNG = ["cross", "lamb", "dove", "lily", "keys"] # The bosses that are in the attic
TRUSS_POSTS = [4.85 - 6.35, 11.12 - 6.35]
PARTS = {
    "truss": lambda: truss(5.05, TRUSS_POSTS), "roof": lambda: roof(39.7, 5.05, TRUSS_POSTS),
    "truss_transept": lambda: truss(5.85, [-5.62, 5.62]), "roof_transept": lambda: roof(16.0, 5.85, [-5.62, 5.62]),
    "wheel": wheel, "niche": niche, "cross": cross, "trough": trough, **{f"boss_{id}": (lambda id=id: boss(id)) for id in HUNG}, "boss_blank": boss,
}

if __name__ == "__main__":
    args = sys.argv[1:]
    sheet = args.pop(args.index("--look") + 1) if "--look" in args else None
    made = {name: PARTS[name]() for name in [a for a in args if a != "--look"] or PARTS}
    for name, m in made.items():
        write(f"roof_{name}", {f"roof_{name}": m}, bake=3 if name == "wheel" else 2, texel=0.35 if name.startswith("roof") else 0.2 if "truss" in name else 0.06)
    if sheet:
        from roof_look import draw
        draw(made, sheet)
