"""The hard parts of the space suit: rings, connectors, hoses, soles, visor and controls. See suits_cloth.py."""
from suits_kit import *

RED_, SILVER = M_ + "#a8371f", M_ + "#c9cdd0"
NECK = 1.482
VISOR = "moon_visor"


def connector(x, y, z, finish, way=(0, 0, 1), size=1.0):
    """A bayonet connector for a hose: a colored body with notches in a silver ring."""
    k = size
    out = [lathe([(.026 * k, -.012), (.031 * k, -.010), (.031 * k, .004), (.027 * k, .007), (.027 * k, .012), (.0235 * k, .013), (.0235 * k, .026), (.020 * k, .028), (.0, .028)], SILVER, sides=20), lathe([(.0238 * k, .012), (.0275 * k, .013), (.0275 * k, .023), (.0238 * k, .024)], finish, sides=20)]
    out += [box((.006, .012, .008), (math.cos(a) * .0275 * k, .012, math.sin(a) * .0275 * k), finish, r=.001, turn=(0, -math.degrees(a), 0), steps=1) for a in (.4, 2.5, 4.6)]
    return placed(out, (x, y, z), way)


def hard_parts():
    from suits_cloth import WRIST, HAND, ANKLE, HEAD
    body, pack, hood, visor, bubble = [], [], [], [], []
    # The neck ring
    body += [lathe([(.124, -.020), (.146, -.018), (.150, -.012), (.150, -.004), (.143, -.001), (.143, .010), (.137, .013), (.124, .013), (.121, .008), (.121, -.018)], SILVER, (0, NECK - .012, -.005), sides=40),
             lathe([(.1505, -.012), (.1535, -.010), (.1535, -.004), (.1505, -.002)], RED_, (0, NECK - .012, -.005), sides=40)]
    body += [box((.030, .020, .014), (0, NECK - .032, .146), RED_, r=.003, steps=1)]
    # Wrist rings
    way = (Vector(HAND) - Vector(WRIST)).normalized()
    for sx in (-1, 1):
        mirror = lambda v: (v[0] * sx, v[1], v[2])
        at, w = Vector(WRIST) - way * .066, way
        ring_ = [lathe([(.052, -.016), (.066, -.014), (.069, -.008), (.069, .002), (.064, .005), (.064, .012), (.052, .013)], SILVER, sides=28), lathe([(.0692, -.007), (.072, -.005), (.072, .000), (.0692, .002)], RED_ if sx > 0 else M_ + "#8b9194", sides=28)]
        body += placed(ring_, mirror(at), mirror(w))
    # A pressure gauge on the right wrist, and a list on the left cuff
    # Six connectors on the chest, in two rows
    for x, y, c in ((-.066, 1.292, RED_), (.070, 1.292, M_ + "#8d9294"), (-.082, 1.205, RED_), (.086, 1.205, M_ + "#8d9294"), (-.064, 1.120, M_ + "#5c6163"), (.066, 1.120, M_ + "#c9a24e")):
        body += connector(x, y, .163 + (.004 if y > 1.2 else 0), c, (x * .9, .05, 1))
    # The zipper's flap ends in a lanyard. The belt's rings and tether
    for sx in (-1, 1):
        body += [tube([(sx * .175 + .016 * math.cos(a), .955 + .018 * math.sin(a), .118) for a in [math.tau * i / 14 for i in range(15)]], .0028, SILVER, sides=6)]
    # Straps for the pack: over the shoulders to the chest, and round the hips
    for sx in (-1, 1):
        line = [(sx * .125, 1.40, -.180), (sx * .128, 1.478, -.120), (sx * .130, 1.500, -.040), (sx * .130, 1.485, .045), (sx * .127, 1.435, .115), (sx * .122, 1.37, .158), (sx * .118, 1.335, .172)]
        body += strap([Vector(p) for p in hose_line(line)], .040, .003, C_ + "#c9c8bd", up=lambda q: (0, (q.y - 1.30) * 2, q.z + .02))
        body += [box((.050, .030, .008), (sx * .119, 1.335, .172), SILVER, r=.003, steps=1, turn=(-14, 0, 0))]
        low = [(sx * .20, .955, -.200), (sx * .232, .96, -.120), (sx * .230, .965, -.02), (sx * .190, .968, .085), (sx * .12, .97, .140)]
        body += strap([Vector(p) for p in hose_line(low)], .034, .003, C_ + "#c9c8bd", up=lambda q: (q.x, 0, q.z + .02))
    # The controls on the chest
    c = (0, 1.395, .226)
    unit = [box((.29, .125, .100), (0, -.0625, 0), WHITE, r=.014), panel(.27, .10, .004, PALE, (0, 0, .051), corner=.012, r=.001), panel(.11, .042, .004, BLACK, (-.055, .018, .054), corner=.008, r=.001)]
    unit += dial(-.055, .018, .054, .015, 7) if False else [box((.092, .003, .001), (-.055, .010 + .005 * i, .0562), CREAM) for i in range(4)]
    unit += [lathe([(0, 0), (.013, 0), (.013, .010), (.010, .013), (0, .013)], E_ + "#c9521d", (x, .0625, .015), sides=16) for x in (-.10, -.055, .055, .10)]
    unit += [box((.016, .034, .010), (x, .060, .012), ORANGE, r=.003, steps=1) for x in (-.010, .014)]
    unit += [box((.026, .05, .012), (.095, -.025, .052), ALU, r=.003, steps=1), box((.040, .012, .030), (0, -.076, .02), ALU, r=.003, steps=1)] + heads(.27, .10, 0, 0, .053, .010, r=.0032)
    unit += [box((.034, .012, .13), (sx * .115, -.050, -.045), C_ + "#c9c8bd", r=.002, steps=1) for sx in (-1, 1)]
    body += moved(unit, c, (-10, 0, 0))
    # Hoses from the pack round the sides to the chest
    for sx, (x, y), c_, wide, drop in ((-1, (-.082, 1.205), 1, .272, .075), (-1, (-.066, 1.292), 1, .250, .030), (1, (.086, 1.205), 1, .272, .075), (1, (.066, 1.120), 0, .255, .080)):
        r = .0148 if c_ else .0095
        path = [(x * 1.02, y, .185), (x * 1.18, y - .004, .222), (sx * .165, y - .030, .222), (sx * (wide - .022), y - drop, .130), (sx * wide, y - drop - .02, .0), (sx * (wide - .008), y - drop + .005, -.12), (sx * .205, y - drop + .02, -.205)]
        body += hose(path, r, V_ + ("#c4c3b9" if c_ else "#8a5a34"), pitch=.0088, sides=9, ends=SILVER, steps=5, deep=.13)
    body += cable([(-.064, 1.120, .185), (-.075, 1.10, .225), (-.17, 1.06, .205), (-.245, 1.02, .08), (-.250, 1.02, -.08), (-.20, 1.05, -.20)], .0085, V_ + "#3a3f3e", 8, 5)
    # Soles of silicone, with ribs
    for sx in (-1, 1):
        outline = [(.067, -.13), (.054, -.150), (.02, -.160), (-.02, -.160), (-.054, -.150), (-.067, -.13), (-.064, -.05), (-.066, .03), (-.077, .12), (-.076, .17), (-.058, .212), (-.02, .232), (.022, .232), (.058, .212), (.076, .17), (.077, .12), (.066, .03), (.064, -.05)]
        base = ring([(sx * (ANKLE[0] + .003) + a * .97, b * .98 + .012) for a, b in smooth_loop(outline)], [(-.010, .0065), (0, .0065), (.0025, .010), (.0025, .026), (0, .031), (-.010, .034)], V_ + "#77857b", smooth=40)
        body.append(base)
        body.append(solid([(sx * (ANKLE[0] + .003) + a * .955, .0066, b * .97 + .012) for a, b in smooth_loop(outline)], [tuple(range(len(smooth_loop(outline))))], V_ + "#5f6b63", close=False))
        for k in range(12):
            z_ = -.125 + .030 * k
            wide = .118 if z_ < .06 else .138 if z_ < .15 else .100
            body.append(box((wide, .0068, .013), (sx * (ANKLE[0] + .003), 0, z_ + .012), V_ + "#5f6b63", r=0))
        # A buckle on the strap
        body += [box((.030, .026, .006), (sx * (ANKLE[0] + .070), .115, .012), SILVER, r=.002, turn=(0, sx * 84, 0), steps=1)]
    # The pack's own metal: handles, connectors underneath, an aerial and a valve
    pack += [tube(bends([(-.10, 1.692, -.31), (-.10, 1.73, -.31), (.10, 1.73, -.31), (.10, 1.692, -.31)], .02), .006, SILVER, sides=8)]
    body += [rod(.0035, (.17, 1.69, -.30), (.17, 1.90, -.33), SILVER, 6), lathe([(0, 0), (.011, 0), (.011, .02), (.005, .024), (0, .024)], BLACK, (.17, 1.685, -.299), sides=12)]
    pack += [box((.10, .06, .006), (.06, 1.24, -.424), ALU, r=.002, steps=1)] + [lathe([(0, 0), (.012, 0), (.012, .012), (0, .014)], RED_, (.035 + .05 * i, 1.27, -.427), (-90, 0, 0), sides=14) for i in range(2)]
    pack += [box((.46, .60, .03), (0, .88, -.168), M_ + "#b4b9bb", r=.01, steps=1)] # What it hangs by
    for x in (-.12, 0, .12):
        pack += connector(x, .862, -.29, (RED_, SILVER, M_ + "#c9a24e")[int(x / .12) + 1], (0, -1, 0), .8)
    # The helmet's hinges, latch and shades
    for sx in (-1, 1):
        hood += placed([lathe([(0, 0), (.030, 0), (.030, .006), (.024, .010), (.012, .011), (.010, .016), (0, .017)], SILVER, sides=22), *hexes([(math.cos(a) * .018, .0095, math.sin(a) * .018) for a in (0, 2.1, 4.2)], .0035, .003, STEEL, (0, 0, 0))], (sx * .1745, 1.632, .010), (sx, 0, 0))
        hood += [box((.012, .034, .016), (sx * .182, 1.60, .055), RED_, r=.003, steps=1)]
    hood += [lathe([(.150, 0), (.164, 0), (.166, .004), (.166, .012), (.162, .016), (.150, .016)], SILVER, (0, NECK - .004, -.005), sides=40)]
    hood += [ring(dense(list(rounded(.268, .178, .056, steps=6))), [(-.004, -.004), (.004, -.004), (.006, 0), (.004, .004), (-.004, .004)], SILVER)]
    edge = hood[-1]
    # Take the rim to the face of the helmet: it lies along the shell.
    def fit(p):
        x, y = p.x, p.z
        k = 1 - (x / .175) ** 2 - ((y - .003) / .186) ** 2
        return Vector((x, 1.622 + y, .005 + .180 * math.sqrt(max(.02, k)) + p.y + .004))
    bend(edge, fit)
    from suits_cloth import HEAD
    grid = [[(math.radians(-66 + 132 * i / 32), math.radians(-44 + 86 * j / 20)) for i in range(33)] for j in range(21)]
    lens = solid([(HEAD[0] + .1625 * math.sin(u) * math.cos(v), HEAD[1] + .1725 * math.sin(v), HEAD[2] + .1755 * math.cos(u) * math.cos(v)) for row in grid for u, v in row],
            [(j * 33 + i, j * 33 + i + 1, j * 33 + i + 34, j * 33 + i + 33) for j in range(20) for i in range(32)], VISOR, close=False)
    for face in lens.data.polygons:
        face.use_smooth = True
    paint(lens, VISOR)
    lay(lens)
    visor.append(lens)
    # The clear helmet that goes under it
    ball_ = [(.128, 0), (.140, .012), (.150, .045), (.1555, .090), (.157, .135), (.152, .185), (.136, .228), (.110, .262), (.075, .285), (.036, .296), (0, .298)]
    bubble += [lathe(ball_, "#e8f0ee r0.03 a0.14", (0, 0, 0), sides=36, crease=80), lathe([(.124, -.004), (.146, -.004), (.149, .001), (.149, .012), (.143, .016), (.128, .016)], SILVER, sides=40), lathe([(.1492, .002), (.152, .003), (.152, .009), (.1492, .010)], RED_, sides=40)]
    bubble += [cut_out(rounded(.15, .10, .035, steps=4), .010, V_ + "#d9d7cc", (0, .16, -.146), (12, 0, 0), r=.003)]
    shade(body + pack + hood, reach=.05, strength=.6, rays=14)
    return {"Hard": body, "PackHard": pack, "HoodHard": hood, "Visor": visor, "Bubble": bubble}


def hose_line(path, steps=5):
    p, out = [Vector(q) for q in path], []
    for i in range(len(p) - 1):
        q = [p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]]
        for s_ in range(steps):
            t = s_ / steps
            out.append(.5 * (2 * q[1] + (q[2] - q[0]) * t + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * t ** 2 + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * t ** 3))
    return out + [p[-1]]


def smooth_loop(outline, steps=2):
    n, out = len(outline), []
    for i in range(n):
        a, b, c, d = (Vector((*outline[(i + k) % n], 0)) for k in (-1, 0, 1, 2))
        for s_ in range(steps):
            t = s_ / steps
            v = .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
            out.append((v.x, v.y))
    return out
