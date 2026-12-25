"""Casts the great brass eagle that carries the Bible. Run it, then import.

  python3 tools/cathedral/bible_eagle.py

Writes art/models/cathedral/bible_eagle.glb. The eagle looks toward -Z, down the nave, and the reader
stands on the +Z side. The book lies on the slope that BOOK describes, which cathedral_bible.py uses too.
"""
import sys

from mesh import *
from roof_sculpt import Clay

BRASS, DARK = "cathedral_bible_brass", "cathedral_bible_dark" # What hands polish, and what they don't reach
BOOK = {"high": 1.235, "out": 0.055, "lean": 27} # The middle of the book's underside, and how far it leans back
CARD_BACK = (.360, .905, .285) # Where the arm for the card of lessons ends
LEAN = math.radians(BOOK["lean"])


def slope(x, down, off=0.0):
    """A point on the slope the book lies on: `down` it toward the reader, `off` above it."""
    return np.array((x, BOOK["high"] - down * math.sin(LEAN) + off * math.cos(LEAN), BOOK["out"] + down * math.cos(LEAN) + off * math.sin(LEAN)))


def stand(m):
    """Three steps with eight sides, a turned stem with leaves round its knop, and an orb."""
    m.lathe([(0, 0), (.335, 0), (.335, .035), (.315, .05), (.315, .062), (.28, .072), (.28, .10), (.262, .115), (.235, .12), (0, .12)], (0, 0, 0), BRASS, 8, turned=22.5)
    for i in range(4): # Feet like waves turned over
        a = math.radians(45 + 90 * i)
        way = np.array((math.sin(a), 0, math.cos(a)))
        m.tube([way * .27 + (0, .055, 0), way * .325 + (0, .062, 0), way * .368 + (0, .046, 0), way * .384 + (0, .024, 0), way * .368 + (0, .012, 0), way * .352 + (0, .020, 0)], [.030, .033, .030, .024, .018, .010], BRASS, 8)
    m.lathe([(.20, .118), (.205, .128), (.19, .142), (.15, .15), (.105, .175), (.078, .215), (.066, .25), (.078, .258), (.082, .268), (.074, .278), (.056, .285), (.052, .30), (.049, .375), (.056, .385), (.064, .392), (.090, .410), (.104, .435), (.104, .452), (.090, .478), (.064, .496), (.056, .503),
             (.049, .513), (.046, .60), (.044, .665), (.052, .672), (.060, .680), (.060, .690), (.050, .698), (.060, .712), (.088, .728), (.094, .738), (.086, .748), (.050, .754), (0, .754)], (0, 0, 0), BRASS, 24)
    for i in range(12): # Ribs on the knop
        a = 2 * math.pi * i / 12
        m.tube([(r * math.sin(a), y, r * math.cos(a)) for r, y in ((.072, .398), (.104, .424), (.111, .4435), (.104, .463), (.072, .489))], [.004, .009, .011, .009, .004], BRASS, 5, caps=False)
    for i in range(8): # Leaves under the orb
        a = 2 * math.pi * i / 8
        out, side = np.array((math.sin(a), 0, math.cos(a))), np.array((math.cos(a), 0, -math.sin(a)))
        rows = [[out * r + (0, y, 0) + side * w * k + out * (-.006 * abs(k)) for k in (-1, 0, 1)] for r, y, w in ((.060, .738, .018), (.090, .756, .026), (.106, .782, .024), (.112, .804, .014), (.122, .816, .002))]
        m.grid(rows, BRASS).grid(rows, BRASS, flip=True)
    m.ball(.093, (0, .835, 0), BRASS, 22)
    m.lathe([(.094, -.007), (.099, -.004), (.099, .004), (.094, .007)], (0, .835, 0), BRASS, 24)


def body():
    c = Clay()
    c.ball((0, 1.075, -.045), (.098, .165, .092), basis=turn(-14)) # Breast and back
    c.ball((0, 1.150, -.090), (.088, .098, .080), .04)
    c.limb([(0, 1.19, -.095), (0, 1.29, -.125), (0, 1.365, -.150)], [.070, .052, .044], .05) # Neck
    c.ball((0, 1.396, -.180), (.046, .041, .066), .025) # Head, long and flat on top
    c.both("limb", (((.012, 1.420, -.236), (.038, 1.424, -.200), (.040, 1.416, -.160))), [.006, .011, .006], .010) # Brows
    c.both("cut_ball", (.043, 1.403, -.210), (.012, .009, .013), .006)
    c.both("limb", ((.055, 1.06, -.035), (.060, .985, -.030), (.052, .935, -.022)), [.052, .043, .022], .025) # Thighs
    c.limb([(0, .985, .020), (0, .915, .075), (0, .835, .125)], [.050, .046, .030], .035, flat=(1.7, 1, 1)) # Tail
    return c


def feather(m, root, tip, up, wide, bend=0.0, material=BRASS, blunt=5, steps=4):
    """One feather, thin at its edges with a rib down the middle, on both faces."""
    root, tip, up = (np.asarray(q, float) for q in (root, tip, up))
    way = tip - root
    side = np.cross(way, up)
    side /= np.linalg.norm(side)
    up = np.cross(side, way)
    up /= np.linalg.norm(up)
    for face in (1, -1):
        rows = []
        for t in np.linspace(0, 1, steps + 1):
            w = wide * (0.55 + 0.45 * min(1, t * 2.5)) * math.sqrt(max(0, 1 - t ** blunt)) + .0008
            mid = root + way * t + up * bend * 4 * t * (1 - t)
            rows.append([mid - side * w, mid + up * face * (.0065 * (1 - .6 * t)), mid + side * w])
        m.grid(rows, material, flip=face < 0)


def wing(m, s):
    """A wing held out flat under the book: the arm along its front edge, and three rows of feathers fanned from it."""
    arm = [(s * .060, 1.205, -.080), slope(s * .150, -.170, -.022), slope(s * .265, -.215, -.018), slope(s * .355, -.200, -.014), slope(s * .405, -.150, -.014)]
    m.tube(arm, [.040, .036, .030, .024, .010], BRASS, 10)
    path = np.array(arm)
    lengths = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    on_arm = lambda u: np.array([np.interp(u * lengths[-1], lengths, path[:, k]) for k in range(3)])
    # Flight feathers, coverts and small coverts. The lower rows hang steeper, so that the nave sees all three.
    for count, long, wide, drop, first, last, steep in ((13, .36, .030, -.012, -4, 62, 4), (11, .24, .028, -.022, 0, 58, 30), (9, .14, .026, -.030, 4, 54, 52)):
        for k in range(count):
            u = k / (count - 1)
            down = LEAN + math.radians(steep + (10 * u if steep < 10 else 0))
            normal = np.array((0, math.cos(down), math.sin(down)))
            root = on_arm(.10 + .88 * u) + normal * drop
            a = math.radians(first + (last - first) * u ** 1.5)
            reach = long * (.80 + .28 * math.sin(math.pi * min(1, .15 + .75 * u)))
            way = np.array((s * math.sin(a), -math.cos(a) * math.sin(down), math.cos(a) * math.cos(down)))
            tip = root + way * reach + normal * (.006 * (k % 2) - .004)
            feather(m, root, tip, normal, wide, bend=-.012 if steep < 10 else .012, blunt=6 if long > .3 else 4)


def plumage(m, clay):
    """Small feathers laid like tiles over the breast, the neck and the thighs."""
    def surface(at, way):
        t = 0.0
        for _ in range(40):
            d = float(clay((at + way * t)[None])[0])
            t += d
            if abs(d) < 1e-4:
                break
        p = at + way * t
        e = .004
        n = np.array([clay((p + np.eye(3)[k] * e)[None])[0] - clay((p - np.eye(3)[k] * e)[None])[0] for k in range(3)])
        return p, n / np.linalg.norm(n), abs(d) < 1e-3
    rows = [(1.335, 9, .015, -.140), (1.300, 10, .017, -.128)] + [(1.262 - .033 * i, 11 + min(i, 3), .021, -.105 + .006 * i) for i in range(9)]
    for r, (y, count, wide, z) in enumerate(rows):
        for k in range(count):
            a = 2 * math.pi * (k + .5 * (r % 2)) / count
            out = np.array((math.sin(a), 0, -math.cos(a)))
            if out[2] > .55: # The back is under the book.
                continue
            p, n, good = surface(np.array((0, y, z)) + out * .3, -out)
            if not good or abs(p[0]) > .125:
                continue
            down = np.array((0, -1, 0)) + n * n[1]
            down /= np.linalg.norm(down)
            side = np.cross(down, n)
            root, long = p + n * .001 - down * .012, wide * 2.3
            rows_ = [[root + down * long * t + side * wide * w * q + n * (.0015 + lift - .004 * abs(q)) for q in (-1, 0, 1)] for t, w, lift in ((0, .7, 0), (.55, 1, .005), (.85, .72, .007), (1, .06, .0065))]
            m.grid(rows_, BRASS, flip=True)


def head(m):
    # The beak: deep where it starts, and hooked
    top = [(0, 1.404, -.228), (0, 1.406, -.246), (0, 1.406, -.268), (0, 1.400, -.290), (0, 1.386, -.305), (0, 1.366, -.309)]
    m.tube(top, [.0225, .0215, .0185, .0145, .0090, .0010], BRASS, 10)
    m.tube([(0, 1.388, -.222), (0, 1.384, -.250), (0, 1.383, -.280)], [.017, .013, .004], BRASS, 8)
    for s in (-1, 1):
        m.ball(.0072, (s * .0405, 1.4025, -.213), DARK, 8)
        for i in range(4): # Loose feathers on the nape
            feather(m, (s * (.010 + .012 * i), 1.402 - .010 * i, -.128 + .002 * i), (s * (.014 + .015 * i), 1.350 - .016 * i, -.092), (0, .5, 1), .012, blunt=3, steps=3)


def feet(m):
    orb, r = np.array((0, .835, 0)), .096
    for s in (-1, 1):
        ankle = np.array((s * .047, .925, -.020))
        m.tube([(s * .052, .955, -.022), ankle], [.020, .015], BRASS, 8)
        for spread in (-26, 6, 38, 178):
            a = math.radians(s * spread)
            way = np.array((math.sin(a), 0, -math.cos(a)))
            pts = []
            for t, off in ((0, .012), (.35, .017), (.7, .012), (1.0, .003)):
                q = ankle + way * (.075 if spread < 90 else .05) * t - (0, .02 + .05 * t * t, 0) - orb
                pts.append(orb + q / np.linalg.norm(q) * (r + off))
            m.tube(pts, [.0125, .0125, .011, .003], BRASS, 7)


def tail(m):
    for k in range(7):
        q = (k - 3) / 3
        feather(m, (q * .035, .955, .062 - .012 * abs(q)), (q * .115, .735 + .030 * abs(q), .175 - .02 * abs(q)), (0, .45, 1), .023, bend=.008, blunt=6)


def desk(m):
    """A plate under the book, with a lip that keeps it from sliding, and two supports down to the back."""
    tilt = turn(BOOK["lean"])
    m.box((.50, .008, .34), slope(0, .005, -.0065), DARK, tilt)
    m.tube([slope(x, .204, .006) for x in (-.25, -.12, 0, .12, .25)], .008, BRASS, 8)
    m.box((.50, .014, .034), slope(0, .188, -.004), BRASS, tilt)
    for s in (-1, 1):
        m.ball(.013, slope(s * .25, .204, .006), BRASS, 8)
    m.tube([(0, 1.05, .0), (0, 1.12, .035), slope(0, .03, -.02)], [.05, .04, .05], DARK, 8)


def curve(points, steps=4):
    """A smooth line through points."""
    p = np.array([points[0], *points, points[-1]], float)
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        out += [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3) for t in np.arange(steps) / steps]
    return np.array(out + [p[-1]])


def card_arm(m):
    """A bracket on the reader's right that holds the card of lessons."""
    m.tube(curve([(.045, .60, 0), (.13, .59, .04), (.24, .645, .12), (.32, .76, .215), (.352, .85, .265), CARD_BACK]), .0105, BRASS, 7)
    m.tube(curve([(.13, .59, .04), (.165, .63, .066), (.205, .64, .085), (.225, .612, .098), (.205, .592, .092), (.190, .604, .084)], 2), np.linspace(.008, .004, 11), BRASS, 5)
    m.lathe([(.0, -.008), (.050, -.008), (.055, 0), (.050, .008), (0, .008)], (0, .60, 0), BRASS, 16)


def shade(m, cell=.007, reach=.10, rays=40):
    """Puts how hidden each point is in uv.x, for bible_brass.gdshader: feelers sent out from it that meet metal."""
    filled = set()
    for ps in m.parts.values():
        for p, _, _, t in ps:
            a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
            n = int(max(np.linalg.norm(b - a, axis=1).max(), np.linalg.norm(c - a, axis=1).max()) / cell) + 2
            for u in np.linspace(0, 1, min(n, 40)):
                for v in np.linspace(0, 1 - u, max(2, int(min(n, 40) * (1 - u)))):
                    filled.update(map(tuple, np.unique(np.floor((a + (b - a) * u + (c - a) * v) / cell).astype(int), axis=0)))
    low = np.min(list(filled), axis=0) - 20
    size = np.max(list(filled), axis=0) - low + 40
    room = np.zeros(size, bool)
    room[tuple((np.array(list(filled)) - low).T)] = True
    k = np.arange(rays) + .5 # Evenly over a sphere
    y, turned = 1 - 2 * k / rays, np.pi * (1 + 5 ** .5) * k
    ways = np.stack([np.sqrt(1 - y * y) * np.cos(turned), y, np.sqrt(1 - y * y) * np.sin(turned)], 1)
    for ps in m.parts.values():
        for i, (p, n, _, t) in enumerate(ps):
            met, weight = np.zeros(len(p)), np.zeros(len(p))
            for way in ways:
                facing = np.clip(n @ way, 0, 1)
                blocked = np.zeros(len(p), bool)
                for far in np.arange(cell * 1.6, reach, cell):
                    spot = np.floor((p + n * cell * 1.7 + way * far) / cell).astype(int) - low
                    blocked |= room[tuple(np.clip(spot, 0, size - 1).T)]
                met += facing * blocked
                weight += facing
            ps[i] = (p, n, np.column_stack([met / (weight + 1e-9), np.zeros(len(p))]), t)
    return m


def eagle():
    m = Mesh()
    stand(m)
    clay = body()
    clay.into(m, BRASS, (-.16, .80, -.25), (.16, 1.46, .20), .0180)
    for part in (plumage,):
        part(m, clay)
    for part in (head, feet, tail, desk, card_arm):
        part(m)
    for s in (-1, 1):
        wing(m, s)
    return shade(m)


if __name__ == "__main__":
    write("bible_eagle", {"eagle": eagle()}, bake=3)
