#!/usr/bin/env python3
"""Makes Katydid, the moon base's lander: art/models/moon_lander/katydid.glb. And pad_things.glb:
Cart, the fuel cart at her pad with its hose laid out, and Post, the box with the switch or the register.

  python3 tools/moon/models/lander.py

She is our own design. +Z is her front, y 0 the underside of her footpads. The meshes:
  Hull      all that is seen from outside and stays together
  Feet      footpads and the lower struts, which the hull sinks toward when she lands
  Dish      the antenna, turned toward the Earth by the script
  Cabin     the inside. The panel's plane is PANEL in lander_ship.gd, and its instruments are in lander_panel.gd
The window's corners A, B, C are also in lander_ship.gd, which draws the landing grid on the glass.
"""
from rover_kit import *

PANELS = "moon_lander_panels" # What is printed on her panels, drawn by tools/assets/moon_lander.py.
dice = np.random.default_rng(69)
GOLD, AMBER, SOOT, SILVER = ("#d59a35", 1), ("#b06a1c", 1), ("#26272a", 1), ("#cfd2d4", 1)
SKIN, SKIN2, SKIN3, GAP = ("#b4b8b7", .55), ("#9a9f9f", .6), ("#c6c9c5", .45), ("#25282a", .3)
STRUT, CHROME = ("#c08a34", 1), ("#dfe1e2", 1)
PANE = ("#30363a", 1)
v3 = lambda *p: np.array(p, float)
unit = lambda p: np.asarray(p, float) / np.linalg.norm(p)
other = lambda p, s: (s * p[0], p[1], p[2])

# The cabin's corners, for x > 0. The window is A, B, C.
A, B, C = (0.30, 5.28, 1.42), (1.23, 4.82, 0.76), (0.46, 3.90, 1.08)
C2, D, E_ = (0.46, 3.90, 1.42), (1.25, 3.58, 0.74), (1.25, 4.82, 0.72)
F, G = (0.46, 3.02, 1.42), (0.78, 3.02, 0.74)
RF, RB, EB, DB, GB = (0.72, 5.46, 0.66), (0.72, 5.46, -0.55), (1.25, 4.82, -0.55), (1.25, 3.58, -0.55), (0.78, 3.02, -0.55)
MIDDLE = v3(0, 4.2, 0.4)


def cabin_faces():
    """[corners, which way is out, name], both sides."""
    one = [([A, C, C2], (1, 0, 0), "reveal"), ([C2, C, D], (0.3, 1, 0.2), "sill"), ([B, C, D, E_], (1, 0, 0.5), "cheek"), ([C2, D, G, F], (1, 0, 0.7), "jaw"),
           ([A, RF, B], (0.4, 1, 0.5), "brow"), ([B, RF, E_], (1, 1, 0.3), "temple"), ([RF, RB, EB, E_], (1, 1, 0), "shoulder"), ([E_, EB, DB, D], (1, 0, 0), "side"), ([D, DB, GB, G], (1, -1, 0), "flank")]
    out = []
    for points, way, name in one:
        out += [(points, way, name), ([other(p, -1) for p in points], (-way[0], way[1], way[2]), name)]
    x = lambda p: other(p, -1)
    return out + [([A, x(A), x(C2), C2], (0, 0, 1), "panel"), ([C2, x(C2), x(F), F], (0, 0, 1), "front"), ([A, x(A), x(RF), RF], (0, 1, 0.3), "crown"), ([RF, x(RF), x(RB), RB], (0, 1, 0), "roof"),
                  ([RB, x(RB), x(EB), x(DB), x(GB), GB, DB, EB], (0, 0, -1), "back"), ([F, x(F), x(G), x(GB), GB, G], (0, -1, 0), "floor")]


# Flat things on slanted faces -------------------------------------------------------------------


def facing(points, out):
    """The corners so ordered that they face `out`, and the face's own way."""
    p = np.asarray(points, float)
    n = sum((np.cross(p[i] - p[0], p[i + 1] - p[0]) for i in range(1, len(p) - 1)), np.zeros(3))
    if n @ np.asarray(out, float) < 0:
        p, n = p[::-1], -n
    return p, unit(n)


def shrunk(p, n, by):
    """The corners with every edge moved inward."""
    m, moved = len(p), []
    into = [np.cross(n, unit(p[(i + 1) % m] - p[i])) for i in range(m)]
    for i in range(m):
        a, b = into[i - 1], into[i]
        moved.append(p[i] + (a + b) * by / max(1 + a @ b, .25))
    return np.array(moved)


def plain(points, out, look, material=PAINT):
    p, _ = facing(points, out)
    return c(solid(p, [tuple(range(len(p)))], "#808080", smooth=0, close=False), look, material)


def plate(points, out, look, lift=.012, gap=.004, edge=.004, material=PAINT):
    """A sheet that stands `lift` off a flat face, with its edge broken."""
    p, n = facing(points, out)
    base = shrunk(p, n, gap)
    rows = [base - n * .004, base + n * (lift - edge), shrunk(base, n, edge) + n * lift]
    m = len(p)
    faces = [(r * m + i, r * m + (i + 1) % m, (r + 1) * m + (i + 1) % m, (r + 1) * m + i) for r in range(2) for i in range(m)] + [tuple(range(2 * m, 3 * m))]
    return c(solid(np.concatenate(rows), faces, "#808080", smooth=20, close=False), look, material)


def split(points, at, way):
    """A flat face cut in two through `at`, across `way`."""
    p, way = np.asarray(points, float), np.asarray(way, float)
    side = (p - np.asarray(at, float)) @ way
    halves = ([], [])
    for i in range(len(p)):
        j = (i + 1) % len(p)
        for k, s in ((0, 1), (1, -1)):
            if side[i] * s >= 0:
                halves[k].append(p[i])
            if side[i] * side[j] < 0:
                halves[k].append(p[i] + (p[j] - p[i]) * side[i] / (side[i] - side[j]))
    return [h for h in halves if len(h) > 2]


def rivets(places, n, look=SKIN2, r=.0075):
    """Low heads, all facing `n`."""
    n = unit(n)
    u = unit(np.cross(n, (0, 1, 0) if abs(n[1]) < .9 else (1, 0, 0)))
    w = np.cross(n, u)
    dots, faces = [], []
    for p in places:
        k = len(dots)
        dots += [p + r * (math.cos(a) * u + math.sin(a) * w) for a in np.arange(5) * math.tau / 5] + [p + n * r * .55]
        faces += [(k + i, k + (i + 1) % 5, k + 5) for i in range(5)]
    return c(solid(dots, faces, "#808080", smooth=180, close=False), look)


def along_edges(points, out, inset=.022, pitch=.075, lift=.012):
    p, n = facing(points, out)
    p = shrunk(p, n, inset) + n * lift
    spots = []
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        m = max(1, round(np.linalg.norm(b - a) / pitch))
        spots += [a + (b - a) * t / m for t in range(m)]
    return rivets(spots, n)


def blanket(points, out, look, puff=.02, parts=(9, 8), seed=0):
    """Crinkled foil between four corners, held down along its edges and slack between them."""
    p, n = facing(points, out)
    a, b = parts
    rough = lambda u, w: math.sin(u * 9.1 + seed * 1.7 + math.sin(w * 6.3 + seed)) * .5 + math.sin(w * 11.3 + seed * 2.3 + math.sin(u * 7.7)) * .5
    dots = []
    for j in range(b + 1):
        for i in range(a + 1):
            u, w = i / a, j / b
            at = (p[0] * (1 - u) + p[1] * u) * (1 - w) + (p[3] * (1 - u) + p[2] * u) * w
            held = (1 - (2 * u - 1) ** 4) * (1 - (2 * w - 1) ** 4)
            dots.append(at + n * (puff * held * (1 + .55 * rough(u, w)) + .003))
    return lay(c(solid(dots, [(j * (a + 1) + i, j * (a + 1) + i + 1, (j + 1) * (a + 1) + i + 1, (j + 1) * (a + 1) + i) for j in range(b) for i in range(a)], "#808080", smooth=60, close=False), look, FOIL), dice.uniform(.5, .8))


def bar(a, b, wide, high, n, look, material=PAINT):
    """A flat strip from a to b, facing n."""
    a, b, n = v3(*a), v3(*b), unit(n)
    side = np.cross(n, unit(b - a)) * wide / 2
    return plate([a - side, b - side, b + side, a + side], n, look, lift=high, gap=0, edge=min(.003, high * .4), material=material)


def block(size, at, look, r=.01, turn=(0, 0, 0), material=PAINT, steps=1):
    """A box around its middle."""
    up = turned(*turn)
    foot = Vector(at) - Vector((lambda q: (q.x, q.z, -q.y))(up.to_3x3() @ game(0, size[1] / 2, 0)))
    return c(box(size, tuple(foot), "#808080", r=r, turn=turn, steps=steps), look, material)


def rod(path, radius, look, sides=8, smooth=0): return c(tube([tuple(map(float, p)) for p in path], radius, "#808080", sides=sides, smooth=smooth), look)


def spun(outline, look, at=(0, 0, 0), turn=(0, 0, 0), sides=24, material=PAINT): return c(lathe(outline, "#808080", tuple(map(float, at)), turn, sides=sides), look, material)


def wrapped(path, radius, look, seed=0, sides=10):
    """A strut in crumpled foil, with tape around it."""
    a, b = v3(*path[0]), v3(*path[-1])
    m = max(3, int(np.linalg.norm(b - a) / .10))
    skin = limb([tuple(a + (b - a) * i / m) for i in range(m + 1)], [radius * (1 + .10 * math.sin(i * 2.4 + seed)) for i in range(m + 1)], "#808080", sides=sides)
    out = [lay(c(skin, look, FOIL), .5)]
    for t in np.arange(.12, .95, .28):
        p = a + (b - a) * t
        q = unit(b - a) * .012
        out.append(rod([p - q, p + q], radius * 1.13, ("#8d8a80", .7), sides=sides))
    return out


# The lower stage --------------------------------------------------------------------------------

HALF, CUT, LOW, HIGH = 1.90, .78, 1.38, 2.88


def octagon(half=HALF, cut=CUT): return [(half, half - cut), (half - cut, half), (-half + cut, half), (-half, half - cut), (-half, -half + cut), (-half + cut, -half), (half - cut, -half), (half, -half + cut)]


def descent():
    out = []
    ring = octagon()
    for i in range(8):
        a, b = v3(ring[i][0], 0, ring[i][1]), v3(ring[(i + 1) % 8][0], 0, ring[(i + 1) % 8][1])
        n = unit((a + b) / 2)
        wide = np.linalg.norm(b - a)
        broad = i % 2 == 1 # The four sides, and between them the quarters.
        columns = [0, .30, .70, 1] if broad else [0, .5, 1]
        for k in range(len(columns) - 1):
            rows = [LOW, LOW + float(dice.uniform(.50, .72)), HIGH] if broad else [LOW, 1.90, HIGH]
            for r in range(2):
                p, q = a + (b - a) * columns[k], a + (b - a) * columns[k + 1]
                up = lambda s, y: s + [0, y, 0]
                look = [GOLD, ("#c07d26", 1), GOLD, ("#c98a2e", 1), SOOT, GOLD, ("#b9741f", 1)][(i * 2 + k * 5 + r * 3) % 7]
                tone = kit_shade(look, dice.uniform(.85, 1.08))
                puff = .028 if broad else .014
                out.append(blanket([up(p, rows[r]), up(q, rows[r]), up(q, rows[r + 1]), up(p, rows[r + 1])], n, tone, puff, (8, 7), i * 7 + k * 3 + r))
                if r == 0: # Tape over the seam between, not quite level.
                    out.append(bar(up(p, rows[1] - .004), up(q, rows[1] + .004), .05, .006, n, kit_shade(AMBER, 1.1), FOIL))
            if k:
                out.append(bar(up(a + (b - a) * columns[k], LOW), up(a + (b - a) * columns[k], HIGH), .045, .008, n, kit_shade(GOLD, .8), FOIL))
        for y in (LOW, HIGH): # The frame at the top and the foot, and a cap on the corner.
            out.append(bar(up(a, y - .02), up(b, y - .02), .085, .022, n, SKIN2))
            out.append(rivets([up(a + (b - a) * t, y - .02) + n * .022 for t in np.linspace(.03, .97, max(4, int(wide / .11)))], n, SKIN3, .009))
        out.append(rod([up(a, LOW - .05), up(a, HIGH + .01)], .026, SKIN2, 8))
    up3 = lambda y, h, c_: [(x, y, z) for x, z in octagon(h, c_)]
    out.append(plain(up3(HIGH, HALF, CUT), (0, 1, 0), SKIN2))
    # The deck: foil in big sheets around the upper stage's foot.
    for i in range(8):
        a, b = ring[i], ring[(i + 1) % 8]
        out.append(blanket([(a[0] * .98, HIGH + .004, a[1] * .98), (b[0] * .98, HIGH + .004, b[1] * .98), (b[0] * .55, HIGH + .004, b[1] * .55), (a[0] * .55, HIGH + .004, a[1] * .55)], (0, 1, 0), kit_shade((AMBER, GOLD)[i % 2], .9), .018, (6, 5), i))
    for i in range(8): # The heat shield below, open around the engine
        a, b = ring[i], ring[(i + 1) % 8]
        out.append(blanket([(a[0], LOW - .02, a[1]), (b[0], LOW - .02, b[1]), (b[0] * .24, LOW + .03, b[1] * .24), (a[0] * .24, LOW + .03, a[1] * .24)], (0, -1, 0), kit_shade(SOOT, dice.uniform(.8, 1.3)), .02, (5, 5), i + 20))
    # The engine
    bell = [(.17, 1.44), (.18, 1.36), (.165, 1.30), (.20, 1.22), (.30, 1.10), (.42, .94), (.52, .77), (.60, .62), (.645, .53)]
    inside = [(r - .014, y) for r, y in bell[::-1]]
    out.append(bell_colors(spun([(.0, 1.44), *bell[::1]][::-1] , ("#8d8a88", .8), sides=44)))
    out.append(spun([bell[-1], (.650, .522), (.640, .520), inside[0]][::-1], ("#b9b2a8", .9), sides=44))
    out.append(spun([*inside, (.0, 1.30)][::-1], ("#2b2523", .35), sides=44))
    for r, y in ((.205, 1.215), (.425, .935), (.605, .615)):
        out.append(spun([(r, y - .012), (r + .014, y - .012), (r + .014, y + .012), (r, y + .012)], ("#6f6b69", .8), sides=44))
    for i in range(12): # Cooling tubes down its neck
        a = math.tau * i / 12
        out.append(rod([((r + .010) * math.cos(a), y, (r + .010) * math.sin(a)) for r, y in bell[3:6]], .007, ("#7d7976", .8), 5))
    out.append(spun([(.46, LOW + .0), (.50, LOW - .035), (.46, LOW - .055), (.42, LOW - .02)], SKIN2, sides=40))
    for i in range(3): # What swings it
        a = math.tau * (i + .3) / 3
        s, k = math.sin(a), math.cos(a)
        out += [rod([(.19 * s, 1.24, .19 * k), (.33 * s, 1.31, .33 * k)], .022, SKIN3), rod([(.30 * s, 1.30, .30 * k), (.44 * s, 1.38, .44 * k)], .032, BLACK)]
    # Lockers on the quarters, and the plate her name is painted on
    for q in range(4):
        a = math.tau * (q + .5) / 4
        things = [block((1.02, .27, .012), (0, 1.66, 2.198), WHITE, .004)]
        things.append(rivets([v3(x, y, 2.204) for x in np.linspace(-.48, .48, 9) for y in (1.55, 1.77)] , (0, 0, 1), SKIN2, .008))
        if q in (0, 3):
            things.append(block((.66, .58, .17), (0, 2.28, 2.215), SILVER, .035, material=FOIL, steps=2))
            things += [block((.54, .46, .014), (0, 2.28, 2.306), SKIN3, .012), block((.20, .035, .03), (0, 2.12, 2.325), ORANGE, .008)]
            things += [block((.05, .09, .03), (x, 2.51, 2.306), SKIN2, .006) for x in (-.18, .18)]
            things.append(rivets([v3(x, y, 2.313) for x in (-.24, 0, .24) for y in (2.09, 2.47)], (0, 0, 1), SKIN2, .009))
        elif q == 1: # The fueling panel
            things += [block((.60, .50, .05), (0, 2.28, 2.19), SKIN3, .012), rivets([v3(x, y, 2.216) for x in np.linspace(-.27, .27, 6) for y in (2.06, 2.50)], (0, 0, 1), SKIN2, .008)]
            for x, y, look in ((-.16, 2.37, ORANGE), (.0, 2.37, SAGE), (.16, 2.37, BRIGHT), (-.16, 2.20, BRIGHT)):
                things.append(spun([(0, .045), (.026, .045), (.040, .038), (.044, .010), (.054, .008), (.054, 0)][::-1], look, (x, y, 2.214), (90, 0, 0), 16))
            things.append(block((.22, .10, .008), (.09, 2.19, 2.218), BLACK, .002))
        else: # The landing radar's box
            things += [block((.52, .42, .22), (0, 2.26, 2.24), WHITE, .03, steps=2), spun([(0, .02), (.12, .02), (.135, .012), (.14, 0)][::-1], ("#5a605c", 0), (0, 2.26, 2.35), (90, 0, 0), 24)]
        out += moved(things, turn=(0, math.degrees(a), 0))
    # Pipes and wires under tape, down two of the sides
    for s in (-1, 1):
        for k, x in enumerate((.42, .47, .52)):
            out.append(rod([(s * 1.945, HIGH + .02, x - .15), (s * 1.955, 2.3, x), (s * 1.955, 1.75, x + .03 * k), (s * 1.93, LOW, x + .02)], .011, (BRIGHT, CREAM, ("#7a4a2a", .2))[k], 6, 4))
        for y in (2.62, 2.12, 1.62):
            out.append(block((.012, .03, .20), (s * 1.965, y, .47), SKIN3, .003))
    return out


def kit_shade(look, by):
    """The same color, lighter or darker."""
    q = [min(255, int(int(look[0][i:i + 2], 16) * by)) for i in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(q), look[1]


def bell_colors(thing):
    """Metal that has been hot: straw, violet and gray in bands toward the throat."""
    at = places(thing.data)[:, 1]
    _, value = colors(thing.data)
    steps = [(.50, "#8f8b86"), (.72, "#837b76"), (.86, "#7c6a55"), (1.0, "#6d5a5c"), (1.12, "#5f6066"), (1.25, "#8d8a88"), (1.5, "#9a9896")]
    for k in range(3):
        value[:, k] = np.interp(at, [s[0] for s in steps], [kit._linear(s[1])[k] for s in steps])
    set_colors(thing.data, value)
    return thing


def leg(index):
    """What stays with the hull, and what stays on the ground, as if this were the front leg."""
    foot, top = v3(0, .24, 3.42), v3(0, 2.55, 1.98)
    way = unit(top - foot)
    mid = foot + (top - foot) * .42
    up, down = wrapped([top + way * .05, mid], .092, (GOLD, STRUT)[index % 2], index), []
    up.append(rod([mid - way * .05, mid + way * .035], .108, ALLOY, 14))
    up.append(rod([mid - way * .062, mid - way * .05], .088, BLACK, 14))
    down.append(rod([foot, mid + (top - mid) * .25], .060, CHROME, 14))
    for s in (-1, 1):
        joint = v3(s * .40, 2.1, 2.32)
        up += wrapped([(s * .95, 1.5, 1.86), mid + (top - mid) * .05], .042, AMBER, s + index, 8)
        up += wrapped([(s * .95, 2.72, 1.88), joint], .032, GOLD, s, 7)
        up += wrapped([joint, mid + (top - mid) * .32], .032, GOLD, s + 3, 7)
        up += [block((.10, .10, .10), (s * .95, y, 1.90), ALLOY, .015) for y in (1.5, 2.72)]
        up.append(spun([(0, .05), (.035, .046), (.05, .02), (.05, -.02), (.035, -.046), (0, -.05)][::-1], ALLOY, joint, (0, 0, 90), 14))
        up.append(rod([mid + (top - mid) * .05 + [s * .09, 0, 0], mid + (top - mid) * .05 + [s * .15, 0, 0]], .045, ALLOY, 12))
    up += wrapped([(-.40, 2.1, 2.32), (.40, 2.1, 2.32)], .028, GOLD, 5, 7)
    up.append(rod([(-.2, 2.55, 1.98), (.2, 2.55, 1.98)], .07, ALLOY, 14))
    # The pad: a shallow dish in foil, with a ball joint and four straps
    pad = spun([(0, .012), (.30, .0), (.42, .035), (.475, .115), (.482, .128), (.474, .134), (.462, .122), (.40, .055), (.28, .035), (.13, .040), (0, .042)], GOLD, (0, 0, 3.42), sides=40, material=FOIL)
    down.append(lay(rumple(pad, .006, .07, index), .5))
    at = lambda r, a, y: (r * math.cos(a), y, 3.42 + r * math.sin(a))
    down.append(rod([at(.478, math.tau * k / 40, .130) for k in range(41)], .009, ALLOY, 6))
    down.append(spun([(.12, .03), (.125, .075), (.10, .10), (.085, .165), (.105, .20), (.108, .25), (.09, .295), (.060, .315), (0, .32)][::1], ALLOY, (0, 0, 3.42), sides=22))
    for k in range(4):
        a = math.tau * (k + .5) / 4
        down.append(rod([at(.11, a, .09), at(.26, a, .085), at(.41, a, .062)], .012, BRUSHED, 6))
    down += [t for t in c(bolts([at(.112, math.tau * k / 8, .072) for k in range(8)], radius=.010, height=.010), BRIGHT)]
    if index == 0:
        return up, down
    # A probe folded up along three of the legs. The ladder's has none.
    up.append(rod([mid + v3(.13, 0, 0), mid + v3(.13, .0, .02) - way * .42, mid + v3(.13, -.05, .05) - way * .55], .010, BRIGHT, 6, 3))
    up += [block((.10, .03, .05), mid + v3(.10, 0, 0) + way * .02, BLACK, .006)]
    return up, down


def porch():
    out = [c(cut_out(rounded(.94, .88, .05, 0, 0), .028, "#808080", (0, 2.915, 1.96), (-90, 0, 0), .006), SKIN2)]
    for s in (-1, 1):
        out.append(rod([(s * .45, 2.95, 1.54), (s * .45, 2.95, 2.38)], .020, ALLOY))
        out.append(rod([(s * .33, 2.90, 2.34), (s * .30, 2.52, 2.02)], .016, ALLOY))
    out += [rod([(-.45, 2.95, z), (.45, 2.95, z)], .020, ALLOY) for z in (1.56, 2.38)]
    out += [block((.88, .022, .020), (0, 2.947, 1.60 + i * .068), ALLOY, .003) for i in range(12)]
    out += [block((.014, .022, .80), (x, 2.945, 1.97), BRUSHED, .002) for x in (-.28, 0, .28)]
    for s in (-1, 1): # Rails to hold on the way out
        out.append(rod([(s * .47, 2.94, 1.58), (s * .47, 3.30, 1.60), (s * .47, 3.36, 1.68), (s * .47, 3.36, 2.18), (s * .47, 3.30, 2.30), (s * .47, 2.94, 2.38)], .019, ORANGE, 10, 4))
        out += [spun([(.019, 0), (.036, 0), (.036, .012), (.022, .024)][::1], ALLOY, (s * .47, 2.945, z), sides=12) for z in (1.58, 2.38)]
        out.append(rod([(s * .47, 3.14, 1.60), (s * .47, 3.14, 2.34)], .012, ORANGE, 8))
    # The ladder, down the front leg
    a, b = v3(0, 2.95, 2.42), v3(0, .62, 3.40)
    lean = b - a
    for s in (-1, 1):
        out.append(rod([a + [s * .22, .0, -.06], a + [s * .22, -.03, .01], b + [s * .22, 0, 0]], .021, ("#cfd1ce", .6), 10, 2))
        out.append(c(ball_(.022, b + [s * .22, 0, 0]), BLACK))
    for i in range(10):
        p = a + lean * (.05 + i * .1)
        out.append(rod([p + [-.22, 0, 0], p + [.22, 0, 0]], .015, ("#cfd1ce", .6), 8))
        out.append(rod([p + [-.155, 0, 0], p + [.155, 0, 0]], .0185, ("#6f746f", .1), 8)) # Rough tape to step on.
        out += [rod([p + [s * .20, 0, 0], p + [s * .245, 0, 0]], .024, ALLOY, 8) for s in (-1, 1)]
    for t in (.22, .52, .82):
        p = a + lean * t
        for s in (-1, 1):
            out.append(rod([p + [s * .22, 0, 0], p + [s * .14, -.10, -.09], p + [0, -.13, -.13]], .013, ALLOY, 7, 2))
    return out


def ball_(r, at, sides=12, rings=7): return lathe([(r * math.sin(math.pi * i / rings), -r * math.cos(math.pi * i / rings)) for i in range(rings + 1)], "#808080", tuple(map(float, at)), sides=sides)


# The upper stage --------------------------------------------------------------------------------


def ascent():
    out = []
    looks = {"jaw": SKIN, "cheek": SKIN2, "side": SKIN, "flank": SKIN2, "sill": BLACK, "reveal": BLACK, "brow": SKIN2, "temple": SKIN, "shoulder": SKIN3, "panel": SKIN, "front": SKIN2, "crown": SKIN, "roof": SKIN2, "back": BLACK, "floor": BLACK}
    # Where the bigger faces are made of several sheets: a place on the seam, and the way across it.
    seams = {"side": [((0, 4.24, 0), (0, 1, .06)), ((0, 4.2, .10), (0, 0, 1))], "jaw": [((.85, 3.42, 1.1), (.1, 1, 0))], "shoulder": [((0, 5, .02), (0, 0, 1))], "flank": [((0, 3.3, .1), (0, 0, 1))], "roof": [((0, 5, -.06), (0, 0, 1))], "front": [], "panel": []}
    for points, way, name in cabin_faces():
        out.append(plain(points, way, GAP))
        if name in ("sill", "reveal", "back", "floor"):
            continue
        pieces = [points]
        for at, across in seams.get(name, []):
            across = (across[0] * (1 if way[0] >= 0 else -1), *across[1:])
            pieces = [half for piece in pieces for half in split(piece, (at[0] * (1 if way[0] >= 0 else -1), *at[1:]), across)]
        for k, piece in enumerate(pieces):
            look = kit_shade(looks[name], dice.uniform(.88, 1.06))
            if name == "shoulder" and k == 1 or name == "flank":
                p, _ = facing(piece, way)
                if len(p) == 4:
                    out.append(blanket(p, way, kit_shade(SOOT if name == "flank" else SILVER, dice.uniform(.9, 1.1)), .014, (7, 6), k + 40))
                    continue
            out.append(plate(piece, way, look))
            if name != "temple":
                out.append(along_edges(piece, way))
    for s in (-1, 1): # The windows: a pane, a deep frame with its bolts, and a shade over it
        a, b, k = (v3(*other(p, s)) for p in (A, B, C))
        way = (s * .5, 0, 1)
        p, n = facing([a, b, k], way)
        out.append(plain(shrunk(p, n, .02) + n * .004, way, PANE))
        outer, inner = shrunk(p, n, -.018), shrunk(p, n, .040)
        rows = np.concatenate([outer - n * .01, outer + n * .026, shrunk(p, n, .032) + n * .030, inner + n * .010, inner - n * .004])
        out.append(c(solid(rows, [(r * 3 + i, r * 3 + (i + 1) % 3, (r + 1) * 3 + (i + 1) % 3, (r + 1) * 3 + i) for r in range(4) for i in range(3)], "#808080", smooth=20, close=False), ("#5d6365", .5)))
        out.append(along_edges([a, b, k], way, .008, .065, .030))
        hood = unit(np.cross(b - a, n)) * -.0
        out.append(plate([a + n * .02 + hood, b + n * .02, b + n * .17 + v3(0, .03, 0), a + n * .17 + v3(0, .03, 0)], (0, 1, .3), SKIN3, .008, 0))
        out.append(plain([a + n * .02 + hood, b + n * .02, b + n * .17 + v3(0, .03, 0), a + n * .17 + v3(0, .03, 0)], (0, -1, -.3), BLACK))
    # The front hatch: a pressed door with ribs, hinges, a handle and its valve
    out.append(c(cut_out(rounded(.84, .82, .10), .03, "#808080", (0, 3.45, 1.443), r=.006, holes=[rounded(.72, .70, .07)]), SKIN2))
    out.append(c(cut_out(rounded(.71, .69, .068), .034, "#808080", (0, 3.45, 1.446), r=.010), SKIN3))
    out += [c(cut_out(rounded(.56, .030, .014), .012, "#808080", (0, y, 1.468), r=.004), SKIN) for y in (3.22, 3.30, 3.60, 3.68)]
    out.append(rivets([v3(x, y, 1.458) for x in np.linspace(-.36, .36, 11) for y in (3.075, 3.825)] + [v3(x, y, 1.458) for x in (-.39, .39) for y in np.linspace(3.14, 3.76, 9)], (0, 0, 1), SKIN3, .008))
    out += [rod([(.10, 3.45, 1.465), (.10, 3.45, 1.515), (.32, 3.45, 1.515), (.32, 3.45, 1.465)], .015, ORANGE, 8, 3)]
    out.append(spun([(0, .038), (.030, .038), (.036, .030), (.038, .008), (.052, .006), (.052, 0)][::-1], ALLOY, (-.16, 3.45, 1.462), (90, 0, 0), 18))
    for y in (3.22, 3.68):
        out += [rod([(-.375, y - .06, 1.478), (-.375, y + .06, 1.478)], .017, ALLOY, 10), block((.09, .07, .014), (-.33, y, 1.466), ALLOY, .003), block((.07, .07, .014), (-.42, y, 1.462), ALLOY, .003)]
    # Handrails up the front, for the way to the roof
    for s in (-1, 1):
        out.append(rod([(s * .20, 3.98, 1.43), (s * .20, 3.98, 1.49), (s * .20, 5.10, 1.49), (s * .20, 5.10, 1.43)], .013, ORANGE, 8, 3))
    # A round cover and a stenciled box between the windows
    out += [spun([(0, .022), (.07, .020), (.085, .008), (.10, .006), (.10, 0)][::-1], SKIN3, (0, 4.72, 1.432), (90, 0, 0), 24), block((.20, .13, .05), (0, 4.36, 1.45), WHITE, .012)]
    # The middle of the ship, in silver and black foil, and the black boxes on her back
    out.append(rumple(block((1.90, 2.2, .95), (0, 4.08, -1.02), SILVER, .12, material=FOIL, steps=3), .0, .2))
    out.append(block((2.12, 1.80, .10), (0, 4.15, -1.545), SKIN2, .015))
    out.append(block((2.04, 1.72, .26), (0, 4.15, -1.66), BLACK, .02))
    for i in range(5):
        for j in range(3):
            x, y = -.78 + i * .39, 3.6 + j * .54
            tone = kit_shade(("#34383a", .25), dice.uniform(.8, 1.4))
            out.append(block((.345, .47, .13), (x, y, -1.835), tone if (i + j) % 4 else kit_shade(WHITE, .9), .012))
            for f in range(7):
                out.append(plate([(x - .15, y - .19 + f * .056, -1.90), (x + .15, y - .19 + f * .056, -1.90), (x + .15, y - .174 + f * .056, -1.90), (x - .15, y - .174 + f * .056, -1.90)], (0, 0, -1), kit_shade(tone, 1.3), .014, 0, .002))
            if j < 2:
                out.append(rod([(x + .1, y + .2, -1.88), (x + .12, y + .27, -1.93), (x + .1, y + .34, -1.88)], .012, ("#a35a34", .1), 6, 3))
    for s in (-1, 1):
        x = s * 1.18
        # Behind the cabin's back wall, or they would show inside.
        big = c(ball_(.50, (x, 3.70, -1.09), 26, 14), GOLD if s > 0 else SILVER, FOIL)
        out.append(lay(rumple(big, .010, .13, s), .6))
        out.append(rod([(x, 3.70 + .51 * math.cos(a), -1.09 + .51 * math.sin(a)) for a in np.linspace(0, math.tau, 33)], .012, ("#8d8a80", .7), 5))
        out.append(lay(rumple(c(ball_(.31, (x, 4.78, -1.05), 18, 10), SILVER, FOIL), .006, .1, s), .6))
        out += [rod([(x, 5.05, -1.05), (x, 5.16, -1.05), (s * .86, 5.2, -1.05)], .014, BRIGHT, 7, 3), rod([(x, 4.18, -1.08), (x, 4.48, -1.05)], .016, BRIGHT, 7)]
        out += [rod([(s * 1.02, y, -.72), (s * 1.24, y + .1, -.60)], .02, ALLOY, 7) for y in (3.4, 4.0)]
        for z, wide in ((.42, 1.30), (-1.45, 1.10)): # Thrusters on their booms
            out += quad(s, z, wide)
    # The roof: hatch and docking ring, aerials, a tracking light, the small window over the pilot
    out.append(spun([(.56, 0), (.56, .05), (.50, .09), (.49, .20), (.455, .235), (.40, .235), (.385, .20), (.38, .12), (.36, .11), (.30, .125), (.08, .14), (0, .142)], WHITE, (0, 5.462, .05), sides=40))
    out.append(spun([(.460, .10), (.505, .10), (.505, .12), (.460, .12)], ORANGE, (0, 5.462, .05), sides=40))
    out += [c(bolts([(.53 * math.cos(a), 5.512, .05 + .53 * math.sin(a)) for a in np.arange(16) * math.tau / 16], radius=.012, height=.010), BRIGHT)][0]
    out += [block((.05, .035, .11), (.43 * math.cos(a), 5.70, .05 + .43 * math.sin(a)), BRUSHED, .006, (0, -math.degrees(a) + 90, 0)) for a in np.arange(6) * math.tau / 6]
    for s in (-1, 1):
        out.append(spun([(.055, 0), (.055, .02), (.030, .04), (.022, .10), (.010, .12), (.008, .55), (0, .56)], WHITE, (s * .86, 5.28, -.9), (-6, 0, -s * 10), 12))
        out += [spun([(0, .0), (.10, .010), (.108, .025), (.10, .040), (0, .055)], WHITE, (s * .96, 5.85, -.955), (-6, 0, -s * 10), 18)]
    out.append(spun([(.10, 0), (.10, .03), (.075, .035), (.075, .06)], BLACK, (0, 5.462, .80), sides=20))
    out.append(lathe([(.070, .055), (.066, .10), (.045, .125), (0, .135)], "#ffe9c0 r0.3 g3", (0, 5.462, .80), sides=20))
    # The boom of the dish ends at the joint in lander_ship.gd.
    out += [rod([(-.70, 5.42, -.2), (-1.38, 5.60, .12)], .028, SKIN3, 10), rod([(-.72, 5.42, .25), (-1.36, 5.58, .12)], .018, SKIN3, 8), spun([(0, -.05), (.05, -.045), (.055, .03), (.03, .05), (0, .055)], ORANGE, (-1.38, 5.60, .12), sides=14)]
    out.append(cable([(-.70, 5.45, -.25), (-1.0, 5.49, -.12), (-1.2, 5.58, .02), (-1.37, 5.64, .10)], .008, ("#a35a34", .1)))
    for s in (-1, 1):
        out.append(rod([(s * .62, 5.47, .52), (s * .62, 5.53, .50), (s * .62, 5.53, -.40), (s * .62, 5.47, -.42)], .012, ORANGE, 8, 3))
    return out


def quad(s, z, wide):
    """Four small nozzles on a boom, with a shield below that turns their heat away."""
    at = v3(s * 1.72, 4.55, z)
    out = [rod([(s * wide * .9, y, z), at + [0, (y - 4.55) * .3, 0]], .028, ALLOY, 8) for y in (4.30, 4.75)]
    out.append(rod([(s * wide * .9, 4.55, z - .16 * (1 if z > 0 else -1)), at], .020, ALLOY, 8))
    out.append(block((.21, .25, .21), at, SILVER, .03, material=FOIL, steps=2))
    out.append(block((.225, .03, .225), at, SKIN3, .006))
    f = 1 if z > 0 else -1
    for way, turn in (((0, 1, 0), (0, 0, 0)), ((0, -1, 0), (180, 0, 0)), ((s, 0, 0), (0, 0, -90 * s)), ((0, 0, f), (90 * f, 0, 0))):
        nozzle = [(.045, 0), (.045, .014), (.026, .022), (.024, .040), (.040, .075), (.062, .125), (.076, .180), (.080, .184), (.078, .178), (.056, .115), (.030, .050), (0, .046)]
        out.append(spun(nozzle, ("#807670", .8), at + v3(*way) * .115, turn, 18))
    p, q = v3(s * 1.22, 3.02, z), v3(s * 1.98, 2.93, z)
    deep = v3(0, 0, .30)
    for up in (1, -1):
        out.append(blanket([p - deep, q - deep, q + deep, p + deep], (0, up, 0), SILVER, .012, (5, 5), z * 3 + s))
    out += [rod([q + deep * k, q + deep * k * .3 + [-s * .45, -.10, 0]], .012, ALLOY, 6) for k in (-1, 1)]
    return out


def dish():
    outline = [(.0, .0), (.10, .012), (.20, .048), (.29, .102), (.335, .140)]
    face = spun(outline, WHITE, turn=(90, 0, 0), sides=36)
    back = spun([(r, y - .006) for r, y in outline][::-1], kit_shade(WHITE, .8), turn=(90, 0, 0), sides=36)
    out = [face, back, rod([(.336 * math.cos(a), .336 * math.sin(a), .139) for a in np.linspace(0, math.tau, 37)], .007, ALLOY, 6)]
    for i in range(8): # Ribs behind
        a = math.tau * i / 8
        out.append(rod([(r * math.cos(a), r * math.sin(a), y - .014) for r, y in outline[1:]], .006, ALLOY, 5))
    for k in range(3):
        a = math.tau * (k + .25) / 3
        out.append(rod([(.27 * math.cos(a), .27 * math.sin(a), .092), (.012 * math.cos(a), .012 * math.sin(a), .33)], .005, ALLOY, 6))
    out += [spun([(.0, .30), (.036, .302), (.040, .31), (.040, .345), (.028, .372), (0, .376)], ORANGE, turn=(90, 0, 0), sides=16), rod([(0, 0, 0), (0, 0, .30)], .008, BRIGHT, 8)]
    out += [block((.10, .10, .11), (0, 0, -.065), BLACK, .015, steps=2), spun([(.0, -.02), (.05, -.02), (.05, .0), (.0, .0)], ALLOY, (0, 0, -.005), (90, 0, 0), 16)]
    return out


# Inside -----------------------------------------------------------------------------------------

I_SAGE, I_DARK, I_GRAY, I_INK, I_CREAM, I_METAL, I_ORANGE, I_BLACK = "#8fa392 r0.6", "#4f6256 r0.6", "#5b655f r0.6", "#141617 r0.7", "#dfe0d8 r0.6", "#aab0b2 r0.35 m0.6", "#d2571e r0.5", "#1c1e1f r0.5"
inward = lambda p: MIDDLE + (np.asarray(p, float) - MIDDLE) * [.955, .965, .955]


def i_plate(points, out, finish, lift=.01, gap=.004, edge=.003): return paint_(plate(points, out, WHITE, lift, gap, edge), finish)


def paint_(thing, finish): return kit.paint(thing, finish)


def printed(points, uv):
    """A panel with its words on it. The corners go around from the lower left, as seen, and `uv` is left, bottom, right, top in the picture."""
    made = solid(points, [(0, 1, 2, 3)], "#808080", smooth=0, close=False)
    c(made, ("#ffffff", 0), PANELS)
    layer = made.data.uv_layers.new(name="UVMap")
    l, b, r, t = uv
    for loop, at in zip(made.data.polygons[0].loop_indices, ((l, b), (r, b), (r, t), (l, t))):
        layer.data[loop].uv = at
    return made


def heads(places, n, finish=I_METAL, r=.005):
    return paint_(rivets(places, n, WHITE, r), finish)


def toggles(spots, n, up):
    """Small switches: a nut, and a bat that points up or down."""
    out, n, up = [], unit(n), unit(up)
    for i, p in enumerate(spots):
        p = np.asarray(p, float)
        lean = up * (.012 if (i * 7) % 5 else -.012)
        out.append(tube([tuple(p), tuple(p + n * .008)], .0085, I_METAL, sides=6))
        out.append(limb([tuple(p + n * .006), tuple(p + n * .020 + lean * .5), tuple(p + n * .034 + lean)], [.0032, .0036, .0052], I_METAL, sides=6))
    return out


def cabin():
    out = []
    looks = {"panel": I_GRAY, "front": I_SAGE, "jaw": I_SAGE, "cheek": I_SAGE, "side": I_SAGE, "flank": I_DARK, "sill": I_INK, "reveal": I_INK, "brow": I_CREAM, "temple": I_CREAM, "shoulder": I_CREAM, "crown": I_CREAM, "roof": I_CREAM, "back": I_SAGE, "floor": I_DARK}
    for points, way, name in cabin_faces():
        p, into = [inward(q) for q in points], [-w for w in way]
        out.append(paint_(plain(p, into, WHITE), I_INK if name in ("jaw", "cheek", "side", "shoulder", "crown", "flank", "roof") else looks[name]))
        if name in ("jaw", "cheek", "side", "shoulder", "crown", "flank", "roof"):
            out.append(i_plate(p, into, looks[name], .008, .008))
            q, n = facing(p, into)
            ring = shrunk(q, n, .03) + n * .008
            out.append(heads([a + (b - a) * t for a, b in zip(ring, np.roll(ring, -1, 0)) for t in np.arange(0, 1, .09 / max(np.linalg.norm(b - a), .09))], n, "#7c837c r0.5"))
    for s in (-1, 1): # The windows' reveals, black so that nothing shines in the glass, with a padded edge
        x = lambda p: v3(*other(p, s))
        mid = (x(A) + x(B) + x(C)) / 3
        for a, b in ((A, B), (B, C), (C, A)):
            p, q = x(a), x(b)
            out.append(paint_(plain([p, q, inward(q), inward(p)], mid - (p + q) / 2, WHITE), I_INK))
            out.append(tube([tuple(inward(p)), tuple(inward(q))], .018, I_INK, sides=8))
        # A bar to hold on to under the glass
        out.append(tube([tuple(inward(x((.62, 3.86, 1.06)))), tuple(inward(x((.62, 3.90, .98)))), tuple(inward(x((1.10, 4.06, .74)))), tuple(inward(x((1.14, 4.02, .78))))], .010, I_ORANGE, sides=8, smooth=3))
    # The instrument panel between the windows: x -0.34..0.34, y 3.97..5.16, z 1.33
    out.append(box((.70, 1.20, .05), (0, 3.965, 1.345), I_DARK, r=.010, steps=1))
    out.append(cut_out(rounded(.72, 1.22, .02), .014, I_BLACK, (0, 4.565, 1.325), r=.003, holes=[rounded(.676, 1.176, .012)]))
    out.append(heads([v3(x, y, 1.317) for x in (-.349, .349) for y in np.linspace(4.0, 5.13, 8)], (0, 0, -1)))
    out.append(box((.76, .022, .15), (0, 5.17, 1.29), I_INK, r=.008)) # Against the glare
    out.append(tube([(-.38, 5.17, 1.215), (.38, 5.17, 1.215)], .014, I_INK, sides=8))
    # Consoles that lean back, one before each window
    k = .9
    slope, flat = v3(0, math.cos(k), math.sin(k)), v3(0, math.sin(k), -math.cos(k)) # Up along the face, and out of it.
    for s in (-1, 1):
        mid = v3(s * .66, 3.62, .84)
        q = [mid + v3(x, 0, 0) + slope * y for x, y in ((.43, -.15), (-.43, -.15), (-.43, .15), (.43, .15))]
        out.append(i_plate([p - flat * .02 for p in q], flat, I_GRAY, .042, 0, .006))
        out.append(printed([p + flat * .0235 for p in shrunk(np.array(q), flat, .008)], (0, .25 if s > 0 else 0, .713, .49 if s > 0 else .24)))
        out.append(box((.86, .44, .16), (s * .66, 3.14, .90), I_SAGE, r=.018))
        out.append(box((.36, .30, .012), (s * .66, 3.20, .815), I_CREAM, r=.008))
        out += [box((.06, .014, .02), (s * .66, 3.44, .81), I_ORANGE, r=.004, steps=1)]
        spots = [mid + v3(-.36 + i * .09, 0, 0) + slope * (-.062 + j * .124) + flat * .0235 for j in range(2) for i in range(9) if not (j == 1 and i in (3, 4, 5))]
        out += toggles(spots, flat, slope)
        for i in (-1, 0, 1): # Three knobs
            p = mid + v3(i * .09, 0, 0) + slope * .062 + flat * .023
            out.append(limb([tuple(p), tuple(p + flat * .004), tuple(p + flat * .005), tuple(p + flat * .022), tuple(p + flat * .024)], [.022, .021, .016, .014, .011], I_BLACK, sides=16))
            out.append(limb([tuple(p + flat * .0245), tuple(p + flat * .0245 + slope * .012)], [.0016, .0016], I_CREAM, sides=4))
        # Guards along the switches
        for y in (-.105, -.02, .105):
            out.append(tube([tuple(mid + v3(-.41, 0, 0) + slope * y + flat * .02), tuple(mid + v3(-.41, 0, 0) + slope * y + flat * .046), tuple(mid + v3(.41, 0, 0) + slope * y + flat * .046), tuple(mid + v3(.41, 0, 0) + slope * y + flat * .02)], .0035, I_METAL, sides=6, smooth=2))
        # Armrests for the hand controllers
        out += [box((.13, .045, .36), (s * .95, 3.955, .42), I_INK, r=.018), tube([(s * .95, 3.12, .36), (s * .95, 3.96, .40)], .020, I_METAL, sides=10)]
        out.append(lathe([(.030, 0), (.034, .004), (.030, .012), (.022, .014)], I_METAL, (s * .95, 4.0, .52), sides=14))
    out += [box((.13, .045, .36), (.18, 3.955, .60), I_INK, r=.018), tube([(.18, 3.05, .60), (.18, 3.96, .60)], .020, I_METAL, sides=10), lathe([(.026, 0), (.030, .004), (.022, .020), (.014, .024)], I_INK, (.18, 4.0, .72), sides=14)]
    # The hatch, from inside, with its handle, its valve and the seal
    out += [cut_out(rounded(.80, .78, .09), .02, I_DARK, (0, 3.44, 1.337), r=.005, holes=[rounded(.70, .68, .07)]), cut_out(rounded(.70, .68, .07), .04, I_CREAM, (0, 3.44, 1.337), r=.010)]
    out += [cut_out(rounded(.54, .022, .01), .010, I_CREAM, (0, y, 1.316), r=.003) for y in (3.20, 3.66)]
    out.append(tube([(-.25, 3.47, 1.315), (-.25, 3.47, 1.265), (.12, 3.47, 1.265), (.12, 3.47, 1.315)], .015, I_ORANGE, sides=10, smooth=3))
    out += [lathe([(.05, 0), (.05, .006), (.034, .010), (.030, .035), (.0, .038)], I_METAL, (.24, 3.44, 1.318), (-90, 0, 0), sides=18), box((.07, .014, .014), (.24, 3.433, 1.272), I_ORANGE, r=.004)]
    # Breakers down both walls
    for s in (-1, 1):
        x = s * 1.155
        z0, z1 = (.433, -.427) if s > 0 else (-.427, .433) # From the left, as seen from inside
        out.append(box((.03, .64, .88), (s * 1.172, 4.18, .02), I_GRAY, r=.008))
        out.append(printed([v3(x, 4.19, z0), v3(x, 4.19, z1), v3(x, 4.81, z1), v3(x, 4.81, z0)], (.0, .50, .69, .99)))
        for j in range(6):
            for i in range(12):
                if (i * 5 + j * 3) % 11 == 0:
                    continue
                p = v3(x, 4.235 + j * .095, -.36 + i * .066)
                far = .032 if (i + 2 * j) % 13 == 5 else .016
                out.append(limb([tuple(p), tuple(p - [s * .003, 0, 0]), tuple(p - [s * .0031, 0, 0]), tuple(p - [s * far, 0, 0])], [.013, .013, .0085, .0085], I_BLACK if (i + j) % 7 else I_ORANGE, sides=8))
        for y in (4.165, 4.835):
            out.append(tube([(s * 1.16, y, -.42), (s * 1.10, y, -.40), (s * 1.10, y, .44), (s * 1.16, y, .46)], .008, I_METAL, sides=8, smooth=3))
    # Behind: the engine's cover to sit on, quilted, with a strap; lockers with latches; hoses
    out.append(c(lathe([(.0, .405), (.30, .405), (.375, .395), (.40, .36), (.40, 0)][::-1], "#808080", (0, 3.05, -.14), sides=32), ("#c4bda9", 0), QUILT))
    out.append(paint_(lathe([(.385, .20), (.408, .20), (.408, .235), (.385, .235)], "#808080", (0, 3.05, -.14), sides=32), I_ORANGE))
    out.append(c(plain([inward(p) + [0, 0, .012] for p in (RB, other(RB, -1), other(EB, -1), other(DB, -1), other(GB, -1), GB, DB, EB)], (0, 0, 1), WHITE), ("#c9c4b2", 0), QUILT))
    for s in (-1, 1):
        for y, h in ((3.45, .5), (4.0, .5), (4.52, .42)):
            tone = I_CREAM if s * y > 0 else I_SAGE
            out += [box((.52, h - .03, .10), (s * .82, y - h / 2 + .015, -.46), tone, r=.016), cut_out(rounded(.44, h - .11, .03), .012, tone, (s * .82, y - .01, -.408), r=.004)]
            out += [box((.11, .030, .022), (s * .82, y + h / 2 - .085, -.402), I_ORANGE, r=.006), box((.12, .036, .004), (s * .82, y - .06, -.4015), "#f0eee4 r0.8", r=.001, steps=1)]
            out += [tube([(s * .82 + e * .2, y - .1 * h, -.401), (s * .82 + e * .2, y + .1 * h, -.401)], .007, I_METAL, sides=6) for e in (-1, 1)]
    out += [box((.86, 1.15, .08), (0, 3.925, -.47), I_SAGE, r=.02), box((.74, .05, .035), (0, 4.88, -.425), I_BLACK, r=.008)]
    # The life support on the back wall: a canister, gauges and a valve
    out.append(lathe([(.0, .0), (.105, .0), (.115, .015), (.115, .33), (.105, .345), (.0, .345)], I_CREAM, (.22, 4.22, -.36), sides=24))
    out += [lathe([(.1155, y), (.1195, y + .003), (.1195, y + .018), (.1155, y + .021)], I_ORANGE, (.22, 4.22, -.36), sides=24) for y in (.05, .275)]
    for i in range(3):
        out += [lathe([(.045, 0), (.045, .014), (.038, .016), (.036, .010), (0, .010)], I_METAL, (-.27 + i * .11, 4.72, -.43), (90, 0, 0), sides=20), paint_(plain([(-.273 + i * .11, 4.72, -.417), (-.267 + i * .11, 4.72, -.417), (-.255 + i * .11 - .02 * i, 4.748, -.417)], (0, 0, 1), WHITE), I_CREAM)]
    out += [torus((-.20, 4.45, -.40), .06, .008, I_ORANGE), tube([(-.20, 4.45, -.43), (-.20, 4.45, -.395)], .012, I_METAL, sides=10), tube([(-.26, 4.45, -.40), (-.14, 4.45, -.40)], .005, I_ORANGE, sides=6), tube([(-.20, 4.39, -.40), (-.20, 4.51, -.40)], .005, I_ORANGE, sides=6)]
    for x, tone in ((-.33, I_DARK), (.03, I_CREAM), (.38, I_CREAM)): # Ribbed hoses
        path = [(x + .05 * math.sin(t * 5 + x * 9), 4.90 - t * 1.25, -.38 + .13 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 60)]
        out.append(limb(path, [.021 + .004 * (i % 2) for i in range(60)], tone, sides=8))
    # Things of theirs: a rolled blanket, a thermos on its shelf, a net with the maps
    out += [box((.40, .016, .22), (-.74, 4.745, -.32), I_METAL, r=.004), limb([(-.98 + .02 * i, 4.825, -.32) for i in range(12)], [.050, .062, .066, .065, .066, .064, .066, .065, .066, .065, .062, .050], "#a84e2a r0.9", sides=14)]
    out.append(lathe([(0, 0), (.046, 0), (.050, .006), (.050, .20), (.036, .22), (.036, .262), (.030, .27), (0, .27)], I_METAL, (-.62, 4.762, -.32), sides=18))
    out.append(lathe([(.0365, .222), (.042, .224), (.042, .268), (.034, .275), (0, .275)], I_DARK, (-.62, 4.762, -.32), sides=18))
    for i in range(3):
        out.append(tube([(.62 + .07 * i, 4.78, -.33 + .02 * i), (.60 + .07 * i, 5.06, -.36 + .02 * i)], .022, ("#e6e1cf r0.8", "#dcd6c2 r0.8", "#e9e6da r0.8")[i], sides=12))
    out.append(box((.30, .10, .12), (.70, 4.745, -.34), I_DARK, r=.01))
    # Overhead: the docking hatch, handholds, two lamps, a rail of spare straps
    out.append(lathe([(.0, -.02), (.27, -.02), (.30, -.035), (.33, -.055), (.36, -.055), (.375, -.04), (.375, .0)][::-1], I_CREAM, (0, 5.40, .05), sides=32))
    out.append(tube([(-.12, 5.385, .05), (-.12, 5.33, .05), (.12, 5.33, .05), (.12, 5.385, .05)], .012, I_ORANGE, sides=8, smooth=3))
    out += [t for t in screws([(.345 * math.cos(a), 5.343, .05 + .345 * math.sin(a)) for a in np.arange(12) * math.tau / 12], I_METAL, .010, (180, 0, 0))]
    for s in (-1, 1):
        out.append(tube([(s * .52, 5.37, .45), (s * .52, 5.29, .43), (s * .52, 5.29, -.25), (s * .52, 5.37, -.27)], .013, I_ORANGE, sides=10, smooth=3))
        out += [box((.085, .035, .23), (s * .24, 5.385, .62), I_CREAM, r=.010), box((.055, .012, .19), (s * .24, 5.376, .62), "#ffe6bd r0.4 g3", r=.004)]
        out.append(tube([(s * .24, 5.41, .50), (s * .30, 5.40, .30), (s * .42, 5.40, .10), (s * .45, 5.40, -.45)], .007, I_INK, sides=6, smooth=5))
    # The floor: ribbed to stand on, with two straps that hold a pilot down
    q, n = facing([inward(p) for p in (F, other(F, -1), other(G, -1), other(GB, -1), GB, G)], (0, 1, 0))
    high = float(q[0][1])
    out += [box((.8 if z > .72 else 1.38, .008, .022), (0, high, z), "#3c4b42 r0.8", r=.003, steps=1) for z in np.arange(-.42, 1.28, .055)]
    for s in (-1, 1):
        out.append(tube([(s * 1.13, 3.55, .30), (s * 1.02, 3.42, .34), (s * .92, 3.50, .36), (s * .90, 3.62, .30)], .006, I_METAL, sides=6, smooth=5))
        out.append(box((.05, .09, .03), (s * 1.135, 3.52, .30), I_BLACK, r=.006))
    return out


def torus(at, r, thick, finish): return tube([(at[0] + r * math.cos(a), at[1] + r * math.sin(a), at[2]) for a in np.linspace(0, math.tau, 29)], thick, finish, sides=8)


# At the pads --------------------------------------------------------------------------------------


def cart():
    out = []
    for z, look in ((.30, WHITE), (-.52, SKIN3)): # Two tanks with straps and domed ends
        out.append(spun([(0, -.95), (.10, -.945), (.22, -.915), (.31, -.86), (.37, -.78), (.395, -.68), (.40, -.60), (.40, .60), (.395, .68), (.37, .78), (.31, .86), (.22, .915), (.10, .945), (0, .95)], look, (0, .92, z), (0, 0, -90), 36))
        for x in (-.52, 0, .52):
            out.append(spun([(.401, -.03), (.412, -.028), (.412, .028), (.401, .03)], ORANGE if x == 0 else ALLOY, (x, .92, z), (0, 0, -90), 36))
        for x in (-.68, .68):
            out.append(spun([(.398, -.006), (.404, 0), (.398, .006)], SKIN2, (x, .92, z), (0, 0, -90), 36))
        out.append(spun([(.07, 0), (.07, .05), (.05, .06), (.05, .10), (.0, .10)], ALLOY, (-.25, 1.31, z), sides=16))
        out.append(rod([(-.25, 1.40, z), (-.25, 1.46, z), (.12, 1.46, z), (.12, 1.42, -.02)], .014, BRIGHT, 8, 4))
        for x in (-.5, .5): # Saddles
            out.append(block((.07, .14, .62), (x, .56, z), SAGE, .01))
    for z in (.62, -.84): out.append(block((1.9, .08, .05), (0, .50, z), SAGE, .008))
    for x in (-.93, -.5, .5, .93): out.append(block((.05, .07, 1.46), (x, .50, -.11), SAGE, .008))
    for x in (-.72, .72): # Wheels with cleats
        out.append(rod([(x, .33, .92), (x, .33, -1.14)], .022, ALLOY))
        out += [rod([(x + k * .16, .48, z), (x, .34, z)], .016, ALLOY, 6) for k in (-1, 1) for z in (.60, -.82)]
        for z in (.80, -1.02):
            out.append(spun([(.235, -.07), (.30, -.085), (.325, -.06), (.33, 0), (.325, .06), (.30, .085), (.235, .07)], RUBBER, (x, .33, z), (90, 0, 0), 32))
            out.append(spun([(.24, .068), (.22, .055), (.20, .02), (.09, .035), (.07, .075), (.03, .08), (0, .08)], ALLOY, (x, .33, z), (90, 0, 0), 32))
            out.append(spun([(0, -.08), (.03, -.08), (.07, -.075), (.09, -.035), (.20, -.02), (.22, -.055), (.24, -.068)], ALLOY, (x, .33, z), (90, 0, 0), 32))
            for i in range(20):
                a = math.tau * i / 20
                out.append(block((.022, .014, .165), (x + .332 * math.sin(a), .33 + .332 * math.cos(a), z), RUBBER, .004, (0, 0, -math.degrees(a))))
    for k in (-1, 1): out.append(rod([(-.93, .50, -.11 + k * .35), (-1.45, .46, -.11)], .022, ALLOY))
    out += [rod([(-1.40, .46, -.11), (-1.62, .44, -.11), (-1.80, .86, -.11)], .024, ALLOY, 10, 4), rod([(-1.80, .86, -.32), (-1.80, .86, .10)], .020, ORANGE, 10)]
    # The pump and its gauge, which is read from the pad's side
    out += [block((.46, .30, .26), (.42, 1.42, -.10), SAGE, .02, steps=2), block((.40, .24, .012), (.42, 1.42, .034), CREAM, .006)]
    out += [spun([(0, .010), (.068, .010), (.072, .024), (.082, .022), (.086, 0)][::-1], ALLOY, (.32, 1.43, .038), (90, 0, 0), 28), spun([(0, .0115), (.066, .0115)][::-1], CREAM, (.32, 1.43, .038), (90, 0, 0), 28)]
    out.append(plate([(.316, 1.428, .051), (.326, 1.436, .051), (.366, 1.472, .051), (.312, 1.434, .051)], (0, 0, 1), BLACK, .002, 0, .0005))
    for y in (1.48, 1.40, 1.33): out.append(spun([(0, .018), (.014, .018), (.018, .012), (.020, 0)][::-1], ORANGE if y < 1.35 else BLACK, (.53, y, .038), (90, 0, 0), 14))
    out += [block((.06, .20, .06), (x, 1.26, -.10), ALLOY, .006) for x in (.25, .59)]
    # The hose
    path = [(.42 + .18, 1.36, -.12), (.86, 1.34, -.05), (1.02, 1.1, .10), (1.10, .6, .24), (1.22, .16, .36)]
    path += [(1.35 + t * 2.2, .05, .40 + .55 * math.sin(t * 7)) for t in np.linspace(0, 1, 16)]
    out.append(c(tube([tuple(map(float, p)) for p in path], .040, "#808080", sides=12, smooth=5), ("#b4521c", 0)))
    out.append(rod([(3.50, .055, .40 + .55 * math.sin(6.8)), (3.72, .055, .82)], .056, ALLOY, 16))
    out.append(rod([(3.66, .055, .74), (3.70, .055, .79)], .068, ORANGE, 16))
    return finish(out, dust=(.62, .22, .05), reach=.10, strength=.55, rays=12)


def post():
    out = [rod([(0, .02, 0), (0, .99, 0)], .028, ALLOY, 14), c(cut_out(rounded(.36, .36, .06), .016, "#808080", (0, .012, 0), (-90, 0, 0), .004), SKIN2)]
    out += [spun([(.028, 0), (.052, 0), (.050, .012), (.034, .040), (.028, .042)], ALLOY, (0, .02, 0), sides=16), rod([(0, .56, 0), (0, .60, 0)], .038, ALLOY, 14)]
    out += [rod([(0, .58, 0), (s * .28, .015, -.20)], .013, ALLOY, 8) for s in (-1, 1)]
    out += [c(bolts([(x, .02, z) for x in (-.14, .14) for z in (-.14, .14)], radius=.012, height=.010), BRIGHT)][0]
    out += [block((.46, .34, .15), (0, 1.14, -.003), WHITE, .025, steps=3), block((.50, .018, .24), (0, 1.325, .02), SKIN3, .006, (6, 0, 0)), block((.41, .29, .010), (0, 1.14, .072), SKIN3, .006)]
    out += [block((.385, .05, .008), (0, 1.245, .076), ORANGE, .003)]
    out += c(screws([(x, y, .077) for x in (-.19, .19) for y in (1.01, 1.27)], radius=.007), BRUSHED)
    out.append(cable([(0, 1.0, -.05), (.05, .8, -.05), (.045, .4, -.04), (.10, .04, -.03), (.5, .01, -.1), (.9, -.03, -.02)], .010, BLACK, 7))
    return finish(out, dust=(.5, .15, .0), reach=.06, rays=12)


def pad_things():
    start()
    nodes = {"Cart": cart(), "Post": post()}
    for things in nodes.values():
        for t in things:
            t.data.validate()
            if not t.data.uv_layers:
                smear(t)
    export("art/models/moon_lander/pad_things.glb", nodes)


def main():
    start()
    up, down = [], []
    for i in range(4):
        a, b = leg(i)
        turn = (0, 90 * i, 0)
        up += moved(a, turn=turn)
        down += moved(b, turn=turn)
    hull = descent() + up + porch() + ascent()
    glow = [t for t in hull if t.data.materials[0].name not in (PAINT, FOIL)]
    nodes = {"Hull": finish([t for t in hull if t not in glow], dust=(.45, .12, .0), reach=.16, strength=.6, rays=14) + glow, "Feet": finish(down, dust=(.62, .30, .05), reach=.12, strength=.5, rays=12), "Dish": finish(dish(), dust=(0, 0, 0), reach=.06, rays=10)}
    inside = cabin()
    shade([t for t in inside if t.data.materials[0].name != PANELS], reach=.10, strength=.65, rays=16)
    for t in inside: # Cloth isn't metal.
        if t.data.materials[0].name == QUILT:
            _, value = colors(t.data)
            value[:, 3] = 0
            set_colors(t.data, value)
    nodes["Cabin"] = inside
    for things in nodes.values():
        for t in things:
            t.data.validate()
            name = t.data.materials[0].name
            if not t.data.uv_layers:
                smear(t) if name == PAINT else lay(t, {FOIL: .6, QUILT: .5}.get(name, 1.0))
    export("art/models/moon_lander/katydid.glb", nodes)


if __name__ == "__main__":
    pad_things()
    if "things" not in sys.argv:
        main()
