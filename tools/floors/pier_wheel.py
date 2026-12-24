"""The Skyline Wheel in the wheel well, and the Lighthouse Slide in the slide well.

The wheel itself is made in game/props/pier/wheel_build.gd, because it moves. Here are its
towers, platform, fences and machinery. The slide's chute and tower are all here. Its path is
worked out again in game/props/pier/wheel_chute.gd, so change `chute_path` in both.
"""
from pier_kit import *

PI = math.pi
CI, TI, II, KI = RUSTY["cream"], RUSTY["teal"], RUSTY["iron"], RUSTY["coral"]
BARE = "pier_boards" # Wood with the paint gone.
OIL = "#15120f r0.25"
RUBBER = "#1c1b1a r0.85"

# --- Shapes in any direction


def oriented(p, q, w, d, mat, **k):
    """A box from p to q, `w` across and `d` deep."""
    v = [q[i] - p[i] for i in range(3)]
    n = math.sqrt(sum(c * c for c in v))
    tip = math.degrees(math.acos(max(-1, min(1, v[1] / n))))
    way = math.degrees(math.atan2(v[0], v[2])) if abs(v[0]) + abs(v[2]) > 1e-6 else 0
    mid = [(p[i] + q[i]) / 2 for i in range(3)]
    return b(w, n, d, mid[0], mid[1] - n / 2, mid[2], mat, turn=[round(tip, 3), round(way, 3), 0], **k)


def rod(p, q, r, mat, sides=6):
    x, y, z = p
    return tube([[0, 0, 0], [q[0] - x, q[1] - y, q[2] - z]], r, mat, x, y, z, sides) if q[1] >= y else rod(q, p, r, mat, sides)


def bolts(points, way, r=0.018):
    turn = {"x": [0, 0, 90], "z": [90, 0, 0], "y": None}[way]
    return [cyl(r * 2, 0.02, x, y - 0.01, z, IRON, turn=turn) for x, y, z in points]


def worn(parts, gone=(), odd=None):
    """Takes pickets out of a fence, and mends one with a bare board."""
    n = -1
    out = []
    for q in parts:
        if q["size"][1] == 0.78:
            n += 1
            if n in gone:
                continue
            if odd and n in odd:
                q = {**q, "material": BARE, "size": [0.06, 0.8, 0.02]}
        out.append(q)
    return out


def moved(parts, x, z, yaw=0):
    """Fences and the like, put where they go in a larger prop. Only for parts that have no turn of their own."""
    c, s_ = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return [{**q, "at": [rn(q["at"][0] * c + q["at"][2] * s_ + x), q["at"][1], rn(q["at"][2] * c - q["at"][0] * s_ + z)], **({"turn": [0, yaw, 0]} if yaw else {})} for q in parts]


# --- The Skyline Wheel. The origin is on the ground under the axle: +X is the window, -X the walk.

AXLE, LEGS, TOWER = 7.9, 3.6, 1.5


def tower(x):
    out = 1 if x > 0 else -1
    parts = []
    for way in (-1, 1):
        foot, head = [x, 0.3, LEGS * way], [x, AXLE - 0.1, 0.16 * way]
        at = lambda t, off=0: [x, foot[1] + (head[1] - foot[1]) * t, foot[2] + (head[2] - foot[2]) * t + off * (1 - 0.55 * t)]
        for off in (-0.2, 0.2):
            parts.append(oriented(at(0, off), at(1, off), 0.1, 0.07, TI))
            parts.append(oriented(at(0.0, off), at(1, off), 0.02, 0.1, TI))
        steps = 15
        for i in range(steps):
            a, c = (-0.2, 0.2) if i % 2 else (0.2, -0.2)
            parts.append(oriented(at(i / steps, a), at((i + 1) / steps, c), 0.03, 0.045, KI if i == 6 and x < 0 and way > 0 else TI))
        parts += [b(0.62, 0.3, 0.95, x, 0, LEGS * way, "#8d867a r0.95", r=0.03), b(0.4, 0.03, 0.72, x, 0.3, LEGS * way, II)]
        parts += bolts([(x + dx, 0.34, LEGS * way + dz) for dx in (-0.14, 0.14) for dz in (-0.29, 0.29)], "y", 0.025)
        parts.append(hit(0.62, 2.4, 0.95, x, 0, LEGS * way))
        # A splice plate halfway, with its bolts.
        c = at(0.5)
        parts.append(b(0.025, 0.34, 0.44, x + 0.062 * out, c[1] - 0.17, c[2], II))
        parts += bolts([(x + 0.08 * out, c[1] + dy, c[2] + dz) for dy in (-0.11, 0.11) for dz in (-0.13, 0, 0.13)], "x")
    z_at = lambda y: LEGS + (0.16 - LEGS) * (y - 0.3) / (AXLE - 0.4)
    for y, mat in ((3.3, TI), (5.6, CI if x < 0 else TI)):
        z = z_at(y)
        for dy in (0, 0.26):
            parts.append(b(0.06, 0.06, 2 * z_at(y + dy), x, y + dy, 0, mat))
        n = round(z * 2 / 0.4)
        for i in range(n):
            za, zc = -z + 2 * z * i / n, -z + 2 * z * (i + 1) / n
            parts.append(oriented([x, y + (0.03 if i % 2 else 0.29), za], [x, y + (0.29 if i % 2 else 0.03), zc], 0.02, 0.03, mat))
    # The head: a gusset plate, a shelf and the bearing the axle lies in.
    parts.append(prism([[-0.62, 0], [0.62, 0], [0.3, 0.75], [-0.3, 0.75]], 0.03, x + 0.065 * out, AXLE - 0.95, 0, TI, turn=[0, 90, 0]))
    parts += bolts([(x + 0.085 * out, AXLE - 0.85 + dy, dz * (1 - dy * 0.7)) for dy in (0, 0.28, 0.56) for dz in (-0.4, 0.4)], "x", 0.022)
    parts += [s(0.34, 0.08, 0.62, x, AXLE - 0.26, 0, II), b(0.26, 0.2, 0.46, x, AXLE - 0.18, 0, CI, r=0.03),
              cyl(0.42, 0.24, x, AXLE - 0.12, 0, CI, turn=[0, 0, 90]), cyl(0.07, 0.1, x, AXLE + 0.19, 0, GOLD), cyl(0.04, 0.05, x, AXLE + 0.28, 0, IRON)]
    # Black grease has run down from the bearing for sixty years.
    parts += [b(0.012, h, w, x + 0.084 * out, AXLE - 0.25 - h, z, OIL) for w, h, z in ((0.05, 0.62, -0.1), (0.03, 0.9, 0.03), (0.06, 0.4, 0.13))]
    return parts


def ladder(x, z0, z1, y1):
    """Up the back of a leg, for the man with the oil can."""
    parts = [oriented([x + dx, 0.3, z0], [x + dx, y1, z1], 0.03, 0.03, II) for dx in (-0.16, 0.16)]
    n = int((y1 - 0.5) / 0.32)
    return parts + [rod([x - 0.16, 0.5 + i * 0.32, z0 + (z1 - z0) * (0.2 + i * 0.32) / (y1 - 0.3)], [x + 0.16, 0.5 + i * 0.32, z0 + (z1 - z0) * (0.2 + i * 0.32) / (y1 - 0.3)], 0.011, II) for i in range(n)]


def drive():
    """The motor, belt and frame that hold a truck tire against the window side of the rim."""
    x, y, z = 1.0, AXLE - 6.42 * math.cos(math.radians(38)), -6.42 * math.sin(math.radians(38))
    parts = [b(0.06, y - 0.12, 0.06, px, 0, z + pz, II) for px in (1.25, 2.1) for pz in (-0.34, 0.34)]
    parts += [b(0.95, 0.06, 0.8, 1.675, y - 0.14, z, II), b(0.95, 0.05, 0.05, 1.675, 0.9, z - 0.34, II), b(0.95, 0.05, 0.05, 1.675, 0.9, z + 0.34, II)]
    parts += [oriented([1.25, 0.1, z + w * 0.34], [2.1, y - 0.2, z + w * 0.34], 0.04, 0.02, II) for w in (-1, 1)]
    parts += [rod([0.86, y, z], [1.75, y, z], 0.035, IRON, 10), b(0.12, 0.16, 0.2, 1.3, y - 0.08, z, CI, r=0.02),
              cyl(0.42, 0.06, 1.68, y - 0.03, z, KI, turn=[0, 0, 90]), # The big pulley.
              cyl(0.3, 0.44, 1.92, 1.0, z, "#4f6b5c r0.6", turn=[0, 0, 90]), b(0.3, 0.1, 0.3, 1.92, 0.95, z, II), cyl(0.12, 0.05, 1.68, 1.2, z, IRON, turn=[0, 0, 90])]
    parts += [cyl(0.315, 0.012, 1.78 + 0.04 * i, 1.215, z, "#3f574a r0.7", turn=[0, 0, 90]) for i in range(8)]
    parts += [oriented([1.68, 1.22, z + w * 0.055], [1.68, y, z + w * 0.2], 0.04, 0.008, RUBBER) for w in (-1, 1)]
    parts += [b(0.34, 0.4, 0.2, 2.1, 1.75, z + 0.42, CI, r=0.02), tube([[0, 0, 0], [0.02, 0.3, 0], [0.1, 0.5, -0.2], [0, 0.7, -0.42]], 0.014, RUBBER, 2.1, 1.1, z + 0.42)]
    parts += [cyl(0.9, 0.004, 1.5, 0.001, z + 0.1, OIL), cyl(0.5, 0.005, 1.1, 0.001, z + 0.55, OIL), cyl(0.3, 0.12, 0.75, 0, z - 0.35, "#5a6468 r0.7 m0.3"), cyl(0.27, 0.004, 0.75, 0.118, z - 0.35, OIL)]
    # An oil can and a rag, both still in use.
    parts += [lathe([[0.05, 0], [0.055, 0.03], [0.05, 0.09], [0.015, 0.13], [0.008, 0.24]], 1.45, y - 0.08, z + 0.3, "#7d2f24 r0.5 m0.3", sides=14), b(0.2, 0.015, 0.14, 1.62, y - 0.08, z - 0.28, "#8c5a4a r0.95", turn=[0, 24, 0])]
    # Twin of the tire on the far side, which only steadies the rim.
    parts += [b(0.06, y - 0.05, 0.06, 1.25, 0, -z + pz, II) for pz in (-0.3, 0.3)] + [b(0.08, 0.06, 0.7, 1.25, y - 0.1, -z, II), rod([0.86, y, -z], [1.3, y, -z], 0.035, IRON, 10)]
    return parts


def platform():
    parts = [hit(1.5, 0.2, 2.8, -1.6, 0, 0)]
    for i in range(20):
        z = -1.33 + i * 0.14
        if i == 14: # A gap somebody has bridged with a road sign's worth of tin.
            parts.append(b(0.7, 0.006, 0.3, -1.5, 0.2, z, "#7f8580 r0.6 m0.5", turn=[0, 3, 0]))
            continue
        parts.append(b(1.5, 0.035, 0.128, -1.6 + (0.02 if i % 5 == 2 else 0), 0.165, z, "pier_boards" if i % 6 else "pier_boards_dark"))
    parts += [b(0.05, 0.165, 2.8, x, 0, 0, KI) for x in (-2.33, -0.88)] + [b(0.03, 0.05, 2.8, -0.86, 0.15, 0, "#c9a05a r0.8")]
    parts += [b(0.028, 0.052, 0.2, -0.858, 0.15, -1.2 + i * 0.4, DARK) for i in range(7)] # Hazard marks.
    return parts


def stand():
    """The operator's post beside the gate, faced from the walk. The levers are made in the script."""
    x, z = -2.62, 1.12
    return [s(0.3, 0.95, 0.42, x, 0, z, KI, r=0.03), b(0.36, 0.05, 0.48, x, 0.95, z, CI, r=0.015), b(0.34, 0.08, 0.46, x, 0, z, II),
            b(0.01, 0.34, 0.3, x - 0.151, 0.45, z, CI, r=0.004), *bolts([(x - 0.16, 0.48 + 0.28 * i, z + 0.12 * w) for i in (0, 1) for w in (-1, 1)], "x", 0.01),
            # The quadrant the lever swings through, with a notch for each speed.
            prism([*arc(0, 0, 0.26, 20, 160, 14), *arc(0, 0, 0.2, 160, 20, 14)], 0.014, x - 0.02, 0.98, z - 0.08, GOLD, turn=[0, 90, 0]),
            # The switch box, on a pipe.
            b(0.05, 0.6, 0.05, x + 0.08, 0.98, z + 0.17, II), b(0.1, 0.34, 0.26, x + 0.04, 1.3, z + 0.17, "#2e3436 r0.7 m0.3", r=0.015),
            hit(0.12, 0.7, 0.28, x + 0.05, 0.95, z + 0.17)]


def arch():
    """Over the gate: two posts, a beam for the sign, and the canvas under it."""
    parts = []
    for z in (-1.42, 1.42):
        parts += [s(0.13, 3.3, 0.13, -2.4, 0, z, CREAM, r=0.02), b(0.2, 0.16, 0.2, -2.4, 0, z, KI), sph(0.2, 0.2, 0.2, -2.4, 3.3, z, GOLD, sides=12),
                  oriented([-2.4, 2.35, z * 0.96], [-2.4, 2.75, z * 0.72], 0.05, 0.05, TI)]
        parts += [b(0.137, 0.06, 0.137, -2.4, y, z, TEAL) for y in (0.9, 1.1, 2.2)]
    parts += [b(0.09, 0.1, 2.84, -2.4, 2.64, 0, CREAM), b(0.09, 0.08, 2.84, -2.4, 3.2, 0, CREAM)]
    flaps = scallops(2.7, 2.64, 0, ["#a8503f r0.95", "#cdc0a4 r0.95"], drop=0.16, wide=0.22)
    for i, q in enumerate(flaps):
        if i in (8,): # Torn away.
            continue
        x, y, z = q["at"]
        parts.append({**q, "at": [-2.46, y, x], "turn": [0, 90, 7 if i == 9 else 0]})
    return parts


def wheel_fences():
    parts = moved(worn(fence(5.75), (9, 24), (15,)), -2.4, -4.32, 90) + moved(worn(fence(5.75), (3, 21, 22), (8,)), -2.4, 4.32, 90)
    parts += moved(fence(0.75), -2.4, -1.02, 90) + moved(fence(0.75), -2.4, 1.02, 90)
    return parts + moved(worn(fence(4.8), (5,)), 0.02, -7.2) + moved(worn(fence(4.8), (17,), (6,)), 0.02, 7.2)


def wheel_still():
    return prop(wheel_fences() + tower(-TOWER) + tower(TOWER) + ladder(TOWER + 0.02, LEGS + 0.42, 0.62, 7.0) + drive() + platform() + stand() + arch(), script="pier/wheel_ride", merge=True)


def slide_fences():
    """Round the well, leaving the way to the door and the end of the chute open."""
    k = RUSTY["coral"]
    parts = moved(worn(fence(6.35, k), (12,), (20, 21)), -3.2, 0, 90) + moved(worn(fence(6.35, k), (30,)), 3.2, 0, 90) + moved(worn(fence(6.35, k), (7, 8), (25,)), 0, -3.2)
    parts += moved(worn(fence(1.55, k), (3,)), -0.95, 2.42, 90) + moved(fence(1.55, k), 1.05, 2.42, 90)
    return parts + moved(fence(1.95, k), 2.15, 3.2) + moved(fence(0.55, k), -1.35, 3.2) + moved(fence(0.55, k), -2.94, 3.2)


def height_board():
    """How tall you must be, with the marks somebody has penciled in at 44 inches."""
    parts = [s(0.34, 1.75, 0.03, 0, 0.12, 0, WALL["navy"], r=0.008), s(0.3, 0.05, 0.3, 0, 0, 0, II), b(0.06, 0.2, 0.05, 0, 0, -0.03, II), b(0.38, 0.05, 0.05, 0, 1.86, 0, GOLD, r=0.01)]
    for inch in range(8, 72, 2):
        parts.append(b(0.09 if inch % 12 == 0 else 0.05, 0.004, 0.003, 0.15 - (0.045 if inch % 12 == 0 else 0.025), inch * 0.0254, 0.0165, "#cdc0a4 r0.9"))
    parts += [b(0.3, 0.012, 0.004, 0, 44 * 0.0254, 0.017, "#b04a38 r0.8"), prism([[-0.05, 0], [0, 0.035], [-0.05, 0.07]], 0.01, -0.09, 44 * 0.0254 - 0.03, 0.02, "#b04a38 r0.8")]
    return prop(parts, script="pier/wheel_height", merge=True)


# --- The Lighthouse Slide. The origin is on the ground at the middle of the tower.

SIDES, WALL_TOP = 12, 13.1
CHUTE = 0.42 # Half its width.
TURN = 990 # Degrees: from the south side round to the west, heading south.
Y0, Y1, OUT = 12.06, 0.55, 3.0


def tower_r(y):
    return 1.75 - 0.70 * y / 13.0


def smooth(a, c, x):
    t = max(0.0, min(1.0, (x - a) / (c - a)))
    return t * t * (3 - 2 * t)


def chute_path(step=1):
    """Points down the middle of the bed, one for each `step` degrees, then the straight run out."""
    fall, total = [0.0], 0.0
    for a in range(TURN):
        total += smooth(0, 60, a) * (1 - 0.6 * smooth(900, 990, a))
        fall.append(total)
    points = [[-0.95 + 0.95 * i / 4, Y0, tower_r(Y0) + 0.49] for i in range(4)]
    for a in range(0, TURN + 1, step):
        y = Y0 - (Y0 - Y1) * fall[a] / total
        r = tower_r(y) + 0.49
        points.append([r * math.sin(math.radians(a)), y, r * math.cos(math.radians(a))])
    x = points[-1][0]
    for i in range(1, 11):
        t = i / 10
        points.append([x, Y1 - 0.3 * t * (1.25 - 0.25 * t), OUT * t])
    return points


def on_bed(p, q, w, h, side, up, mat, long=1.0, **k):
    """A board lying along the chute from p to q, `side` out from its middle and `up` above it."""
    v = [q[i] - p[i] for i in range(3)]
    n = math.sqrt(sum(c * c for c in v))
    pitch, yaw = -math.asin(v[1] / n), math.atan2(v[0], v[2])
    # Local x after turning is level, and local y leans back with the slope.
    ax = [math.cos(yaw), 0, -math.sin(yaw)]
    ay = [math.sin(pitch) * math.sin(yaw), math.cos(pitch), math.sin(pitch) * math.cos(yaw)]
    c = [(p[i] + q[i]) / 2 + ax[i] * side + ay[i] * (up + h / 2) for i in range(3)]
    return b(w, h, n * long, c[0], c[1] - h / 2, c[2], mat, turn=[round(math.degrees(pitch), 3), round(math.degrees(yaw), 3), 0], **k)


def cut(poly, a, c, keep):
    """The part of a polygon on one side of the line y = a x + c."""
    out = []
    far = lambda p: (p[1] - a * p[0] - c) * keep
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        fp, fq = far(p), far(q)
        if fp >= 0:
            out.append(p)
        if fp * fq < 0:
            t = fp / (fp - fq)
            out.append([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t])
    return out


def shell():
    """Twelve tapering sides, each cut into slanting stripes that join up into a spiral."""
    parts = []
    lean = math.degrees(math.atan2(0.70, 13.0))
    half = lambda y: tower_r(y) * math.tan(PI / SIDES) - 0.009 # The gaps let the light through.
    period, stripes = 3.3, (WALL["coral"], WALL["cream"])
    for i in range(SIDES):
        yaw = 360 / SIDES * i
        low = 2.12 if i == 0 else 0.0
        y_mid = (low + WALL_TOP) / 2
        whole = [[-half(low), low], [half(low), low], [half(WALL_TOP), WALL_TOP], [-half(WALL_TOP), WALL_TOP]]
        climb = period / SIDES # One stripe pair for each time round.
        for k in range(-3, 12):
            base = period / 2 * k + climb * i
            slope = climb / (2 * tower_r(y_mid) * math.tan(PI / SIDES))
            piece = cut(cut(whole, slope, base, 1), slope, base + period / 2, -1)
            if len(piece) < 3 or max(p[1] for p in piece) - min(p[1] for p in piece) < 0.02:
                continue
            mat = stripes[k % 2]
            if (i, k) in ((3, 2), (7, 5), (10, 1)):
                mat = BARE
            if (i, k) in ((5, 4), (2, 6)): # Two boards lost, and what is left of them.
                piece = cut(piece, 0, min(p[1] for p in piece) + 0.75, -1)
                if len(piece) < 3:
                    continue
            y0 = min(p[1] for p in piece)
            y1 = max(p[1] for p in piece)
            mid = (y0 + y1) / 2
            r = tower_r(mid)
            across = max(map(abs, [p[0] for p in piece]))
            local = [[p[0], p[1] - y0] for p in piece]
            o = prism(local, 0.035, r * math.sin(math.radians(yaw)), y0, r * math.cos(math.radians(yaw)), mat, turn=[round(-lean, 3), yaw, 0])
            o["size"][0] = rn(2 * across)
            parts.append(o)
        # Bare planks inside. Dusk shows between some of them.
        for j in range(4):
            lo, hi = 0.0 if i else 2.12, WALL_TOP - 0.02
            edge = lambda y, k: (half(y) - 0.03) * (k / 2 - 1)
            r = tower_r((lo + hi) / 2) - 0.034
            sx, cz = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
            pts = [[edge(lo, j) + 0.004, 0], [edge(lo, j + 1) - 0.004, 0], [edge(hi, j + 1) - 0.004, hi - lo], [edge(hi, j) + 0.004, hi - lo]]
            parts.append(prism(pts, 0.016, r * sx, lo, r * cz, "pier_boards_dark" if (i * 5 + j) % 7 else BARE, turn=[round(-lean, 3), yaw, 0]))
            if j and (i * 3 + j) % 4 != 1:
                a0, a1 = lo + 0.4 + (i * 7 + j * 5) % 9 * 0.5, hi - 0.3 - (i * 5 + j * 3) % 8 * 0.6
                slit = [[edge(a0, j) - 0.0035, 0], [edge(a0, j) + 0.0035, 0], [edge(a1, j) + 0.0035, a1 - a0], [edge(a1, j) - 0.0035, a1 - a0]]
                q = tower_r((a0 + a1) / 2) - 0.024
                parts.append(prism(slit, 0.004, q * sx, a0, q * cz, "#a9bccb g0.9", turn=[round(-lean, 3), yaw, 0]))
        # Posts at the corners, inside, and rings between them.
        a = math.radians(yaw + 180 / SIDES)
        c = lambda y, off=0.05: [(tower_r(y) / math.cos(PI / SIDES) - off) * math.sin(a), y, (tower_r(y) / math.cos(PI / SIDES) - off) * math.cos(a)]
        parts.append(oriented(c(0), c(WALL_TOP), 0.07, 0.07, BARE))
        e = math.radians(yaw - 180 / SIDES)
        for n, y in enumerate((2.9, 5.5, 8.1, 10.7)):
            r = tower_r(y) / math.cos(PI / SIDES) - 0.05
            parts.append(oriented([r * math.sin(e), y, r * math.cos(e)], [r * math.sin(a), y, r * math.cos(a)], 0.05, 0.09, BARE))
        # Solid only as high as anybody can reach, from the ground and from each deck.
        if i:
            r = tower_r(1.2)
            o = hit(2 * half(1.2) + 0.02, 2.6, 0.06, r * math.sin(math.radians(yaw)), 0, r * math.cos(math.radians(yaw)))
            o["turn"] = [0, yaw, 0]
            parts.append(o)
    # A skirt of tarred boards at the foot, except at the door.
    for i in range(1, SIDES):
        yaw = 360 / SIDES * i
        parts.append(b(2 * half(0) + 0.05, 0.34, 0.03, (tower_r(0.17) + 0.03) * math.sin(math.radians(yaw)), 0, (tower_r(0.17) + 0.03) * math.cos(math.radians(yaw)), WALL["navy"], turn=[round(-lean, 3), yaw, 0]))
    for x in (-0.445, 0.445): # Door frame.
        parts.append(b(0.06, 2.14, 0.1, x, 0, tower_r(1.0) + 0.0, WALL["navy"], turn=[round(-lean, 3), 0, 0]))
    parts.append(b(0.98, 0.08, 0.14, 0, 2.08, tower_r(2.1) + 0.02, WALL["navy"]))
    # Little windows, dark and one lit, the way lighthouses have them.
    for i, y, lit in ((0, 7.0, True), (4, 5.0, False), (8, 9.4, True), (0, 10.4, False)):
        yaw, r = 360 / SIDES * i, tower_r(y + 0.25) + 0.025
        sx, cz = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
        parts += [b(0.36, 0.52, 0.03, r * sx, y, r * cz, WALL["navy"], turn=[round(-lean, 3), yaw, 0]), b(0.26, 0.42, 0.03, (r + 0.006) * sx, y + 0.05, (r + 0.006) * cz, "#ffcf8e g0.9" if lit else "#1d2830 r0.3", turn=[round(-lean, 3), yaw, 0]),
                  b(0.025, 0.42, 0.035, (r + 0.008) * sx, y + 0.05, (r + 0.008) * cz, CREAM, turn=[round(-lean, 3), yaw, 0]), b(0.26, 0.025, 0.035, (r + 0.008) * sx, y + 0.25, (r + 0.008) * cz, CREAM, turn=[round(-lean, 3), yaw, 0])]
    return parts


def lantern():
    """The gallery, the glass room and its roof. The lamp in it is made by the script."""
    y = WALL_TOP
    ring = lambda r, n, off=0.0: [[r * math.sin(2 * PI * (i + off) / n), r * math.cos(2 * PI * (i + off) / n)] for i in range(n)]
    parts = [lathe([[1.0, 0], [1.02, 0.02], [1.3, 0.16], [1.32, 0.16], [1.32, 0.22], [0.78, 0.22]], 0, y - 0.02, 0, KI, sides=24)]
    parts += [lathe([[0.78, 0], [0.84, 0], [0.84, 0.36], [0.88, 0.36], [0.88, 0.4], [0.76, 0.4]], 0, y + 0.2, 0, WALL["cream"], sides=16)]
    top = y + 1.75
    for x, z in ring(0.8, 8, 0.5): # Turned so that none stands before the ladder.
        parts.append(b(0.045, 1.2, 0.045, x, y + 0.58, z, KI, turn=[0, round(math.degrees(math.atan2(x, z)), 2), 0]))
    for h in (1.0, 1.4):
        pts = ring(0.8, 24)
        parts.append(tube([[x, 0, z] for x, z in pts + pts[:1]], 0.012, KI, 0, y + h, 0, 5))
    parts.append(lathe([[0.95, 0], [1.02, 0.02], [0.98, 0.1], [0.72, 0.34], [0.4, 0.62], [0.2, 0.74], [0.16, 0.78], [0.2, 0.86], [0.2, 0.98], [0.1, 1.06], [0.02, 1.1], [0.012, 1.7]], 0, top, 0, KI, sides=16))
    parts += [sph(0.1, 0.1, 0.1, 0, top + 1.55, 0, GOLD, sides=10), b(0.5, 0.02, 0.012, 0.05, top + 1.38, 0, IRON), prism([[0, -0.0], [0.14, 0.06], [0, 0.12]], 0.012, 0.3, top + 1.33, 0, GOLD),
              prism([[0, 0], [0.12, 0.02], [0.12, 0.12], [0, 0.14]], 0.012, -0.26, top + 1.32, 0, GOLD)]
    # The gallery's railing has lost one post, and leans there.
    for i, (x, z) in enumerate(ring(1.25, 16)):
        if i != 5:
            parts.append(b(0.022, 0.5, 0.022, x, y + 0.2, z, CI))
    for h in (0.42, 0.7):
        pts = ring(1.25, 32)
        parts.append(tube([[x, (-0.05 if i % 32 in (9, 10, 11) else 0) + 0.05, z] for i, (x, z) in enumerate(pts + pts[:1])], 0.013, CI, 0, y + h - 0.05, 0, 6))
    return parts


def chute():
    """The sides, rail and brackets. The bed is a model: tools/assets/pier_wheel.py shapes it."""
    path = chute_path(12)
    parts = []
    for i in range(len(path) - 1):
        p, q = path[i], path[i + 1]
        flat = i < 4 or i >= len(path) - 11
        long = 1.03 if flat else 1.16 # Long enough to close the outer edge of the bend.
        # The bend goes to the left, so the tower is on the +side of the board and the drop on the other.
        parts.append(on_bed(p, q, 0.025, 0.2, CHUTE, -0.03, WALL["teal"], 1.04))
        if i != 47:
            parts.append(on_bed(p, q, 0.025, 0.42, -CHUTE, -0.03, BARE if i in (22, 23, 61) else WALL["coral" if i % 4 < 2 else "cream"], long))
    lip = []
    for i, p in enumerate(path):
        a, c = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        dx, dz = c[0] - a[0], c[2] - a[2]
        n = math.hypot(dx, dz)
        lip.append([p[0] - dz / n * CHUTE, p[1] + 0.4, p[2] + dx / n * CHUTE])
    parts.append(tube([[x, y, z] for x, y, z in lip], 0.024, CI, sides=7))
    # Brackets off the tower, and posts where it nears the ground.
    for i in range(6, len(path) - 11, 3):
        x, y, z = path[i]
        r = math.hypot(x, z)
        ux, uz = x / r, z / r
        inner, outer = tower_r(y) + 0.0, r + CHUTE - 0.02
        parts.append(oriented([ux * inner, y - 0.08, uz * inner], [ux * outer, y - 0.08, uz * outer], 0.05, 0.07, BARE))
        if y > 1.4:
            low = tower_r(y - 0.75)
            parts.append(oriented([ux * low, y - 0.8, uz * low], [ux * (outer - 0.1), y - 0.1, uz * (outer - 0.1)], 0.04, 0.055, BARE))
        else:
            parts += [s(0.07, y - 0.1, 0.07, ux * (outer - 0.05), 0, uz * (outer - 0.05), BARE)]
    x = path[-1][0]
    for z in (0.4, 1.6, 2.8):
        parts += [b(0.06, 0.16 if z > 2 else 0.24, 0.9, x, 0, z, BARE, turn=[0, 90, 0])]
    parts += [hit(2 * CHUTE + 0.05, 0.75, 3.4, x, 0, 1.3)]
    return parts


def landing_stage():
    """The step from the railing on level 38 to the head of the chute."""
    y = 12.0
    parts = [b(0.115, 0.035, 2.02, -1.24 + i * 0.125, y - 0.035, 2.16, "pier_boards" if i % 5 else BARE) for i in range(20)]
    parts += [b(2.5, 0.12, 0.06, -0.05, y - 0.16, z, BARE) for z in (1.22, 2.1, 3.1)]
    parts += [oriented([x, y - 1.35, tower_r(10.6) - 0.02], [x, y - 0.12, 2.9], 0.07, 0.09, BARE) for x in (-0.42, 0.42)]
    for x, z0, z1 in ((-1.27, 1.2, 3.15), (1.17, 2.12, 3.15)):
        parts += [b(0.06, 0.95, 0.06, x, y, z, CREAM) for z in (z0, z1)] + [b(0.05, 0.06, z1 - z0, x, y + h, (z0 + z1) / 2, CI) for h in (0.45, 0.9)]
    return parts


def ladder_room():
    """Inside the foot of the tower: a ladder up to the lamp, and what Wendell Oake kept there."""
    foot, head = -1.36, -0.72
    at = lambda y: foot + (head - foot) * y / 13.4
    parts = [oriented([x, 0, foot], [x, 13.9, at(13.9)], 0.045, 0.06, BARE) for x in (-0.2, 0.2)]
    parts += [rod([-0.2, 0.3 * i, at(0.3 * i)], [0.2, 0.3 * i, at(0.3 * i)], 0.016, WOOD, 6) for i in range(1, 46)]
    parts.append(hit(0.5, 2.4, 0.1, 0, 0, foot))
    # A shelf of tins, a coat on a nail, a stool and a coil of rope.
    parts += [b(0.5, 0.025, 0.2, -1.12, 1.25, -0.62, BARE, turn=[0, 60, 0]), lathe([[0.05, 0], [0.05, 0.12], [0.02, 0.15], [0.02, 0.17]], -1.2, 1.275, -0.5, "#7d2f24 r0.5 m0.3", sides=14),
              lathe([[0.045, 0], [0.045, 0.1], [0.04, 0.11]], -1.1, 1.275, -0.66, "#5a6a5f r0.5 m0.3", sides=14), cyl(0.09, 0.07, -1.02, 1.275, -0.78, "#c9a05a r0.6 m0.3")]
    parts += [lathe([[0.0, 0], [0.17, 0], [0.17, 0.03], [0.0, 0.03]], 1.0, 0.45, -0.55, WOOD, sides=16)] + [oriented([1.0 + 0.17 * math.sin(a), 0, -0.55 + 0.17 * math.cos(a)], [1.0 + 0.1 * math.sin(a), 0.45, -0.55 + 0.1 * math.cos(a)], 0.03, 0.03, WOOD) for a in (0, 2.1, 4.2)]
    ring = [[0.17 * math.cos(t * 0.52), 0.012 + t * 0.0016, 0.17 * math.sin(t * 0.52)] for t in range(60)]
    parts.append(tube(ring, 0.014, "#a08a5e r0.95", 1.0, 0.0, 0.35, 5))
    parts += [cyl(0.03, 0.08, 1.33, 1.62, 0.35, IRON, turn=[0, 0, 90]), lathe([[0.05, 0], [0.16, 0.1], [0.14, 0.5], [0.05, 0.62], [0.02, 0.66]], 1.24, 0.98, 0.33, "#3c4a55 r0.95", sides=9)] # An oilskin.
    parts += [sph(0.07, 0.1, 0.07, 0, 2.5, 0, BULB, sides=8), rod([0, 2.58, 0], [0, 2.95, 0], 0.005, RUBBER), oriented([-1.6, 2.95, 0], [1.6, 2.95, 0], 0.05, 0.07, BARE)]
    return parts


def mats(n, seed=0):
    """Coir mats in a pile: brown, frayed, each with a canvas edge."""
    parts = []
    for i in range(n):
        turn, x, z = ((i * 37 + seed) % 11 - 5) * 1.1, ((i * 53 + seed) % 7 - 3) * 0.008, ((i * 29 + seed) % 7 - 3) * 0.008
        parts += [b(0.5, 0.032, 0.86, x, i * 0.036, z, ("#7c5f3d r1", "#86683f r1", "#6f5538 r1")[i % 3], r=0.012, turn=[0, turn, 0]),
                  b(0.515, 0.034, 0.05, x, i * 0.036, z + 0.4, "#a8503f r0.95" if i % 4 else "#4b7f79 r0.95", r=0.01, turn=[0, turn, 0])]
    return parts


def slide_gate():
    """On level 38: posts, the sign's beam and a pile of mats, in front of the railing."""
    parts = []
    for x in (-1.15, 1.15):
        parts += [s(0.11, 2.95, 0.11, x, 0, 0, CREAM, r=0.02), b(0.18, 0.14, 0.18, x, 0, 0, KI), sph(0.17, 0.17, 0.17, x, 2.95, 0, GOLD, sides=12)] + [b(0.117, 0.06, 0.117, x, y, 0, "#a8503f r0.8") for y in (0.8, 1.0, 1.9)]
    parts += [b(2.3, 0.09, 0.08, 0, 2.2, 0, CREAM), b(2.3, 0.08, 0.08, 0, 2.86, 0, CREAM)]
    return prop(parts + [q for i, q in enumerate(scallops(2.2, 2.2, 0.05, ["#4b7f79 r0.95", "#cdc0a4 r0.95"], drop=0.15, wide=0.2)) if i != 3], merge=True)


def mat_pile():
    return prop([hit(0.55, 0.5, 0.9, 0, 0, 0), b(0.6, 0.06, 0.95, 0, 0, 0, BARE)] + [{**q, "at": [q["at"][0], rn(q["at"][1] + 0.06), q["at"][2]]} for q in mats(12)], merge=True)


def mat_rack():
    """At the foot of the slide. Mats hang over its rails to air. Faces +Z."""
    parts = [hit(0.72, 1.2, 0.4, 0, 0, 0)]
    for x in (-0.34, 0.34):
        parts += [b(0.05, 1.2, 0.05, x, 0, -0.14, TEAL), b(0.05, 0.62, 0.05, x, 0, 0.14, TEAL), b(0.05, 0.05, 0.36, x, 0.02, 0, TEAL)]
    parts += [rod([-0.36, 1.18, -0.14], [0.36, 1.18, -0.14], 0.02, WOOD, 8), rod([-0.36, 0.62, 0.14], [0.36, 0.62, 0.14], 0.02, WOOD, 8)]
    for y, z, long, x in ((1.19, -0.14, 0.42, -0.02), (0.63, 0.14, 0.38, 0.05)):
        parts += [b(0.5, long, 0.028, x, y - long, z + way * 0.036, "#7c5f3d r1", r=0.01, turn=[-way * 2.5, 0, 0]) for way in (-1, 1)]
        parts += [b(0.5, 0.028, 0.1, x, y + 0.008, z, "#86683f r1", r=0.013), b(0.51, 0.05, 0.032, x, y - long, z + 0.044, "#a8503f r0.95", r=0.01)]
    return prop(parts, merge=True)


def landing_mats():
    """Where riders come to rest. Thin enough to walk over."""
    parts = [b(1.15, 0.025, 1.0, 0, 0, 0.5 + 1.02 * i, WALL["navy"] if i % 2 else "#4b5f63 r0.95", r=0.01) for i in range(2)]
    parts += [b(1.17, 0.006, 0.07, 0, 0.022, 0.05 + 1.02 * i, "#c9a05a r0.9") for i in range(2)] + [b(0.12, 0.004, 0.75, -0.18, 0.026, 1.4, "#8d8a80 r0.9", turn=[0, 12, 0])] # Tape.
    return prop(parts, merge=True)


PROPS = {
    "pier_wheel_ride": wheel_still(),
    "pier_wheel_height": height_board(),
    "pier_wheel_slide": prop(shell() + lantern() + chute() + landing_stage() + ladder_room() + slide_fences(), script="pier/wheel_slide", merge=True,
                             models=[{"scene": "res://art/models/pier_wheel/chute.glb", "at": [0, 0, 0]}],
                             seats=[{"at": [1.0, 0.48, -0.55], "yaw": -61, "size": [0.4, 0.6, 0.4]}]),
    "pier_wheel_slide_gate": slide_gate(),
    "pier_wheel_mat_pile": mat_pile(),
    "pier_wheel_mat_rack": mat_rack(),
    "pier_wheel_landing": landing_mats(),
}

X, Z = 17.4, 6.0 # The wheel.
SX, SZ = 12.7, -11.2 # The slide.
LAND = SX - (tower_r(Y1) + 0.49)


def place():
    props = [
        P("wheel_ride", "pier_wheel_ride", X, Z),
        sign("wheel_sign", X - 2.46, Z, -90, 2.74, "SKYLINE WHEEL", 2.6, 0.48, chase=3.0, board="pier_wall_navy"),
        P("wheel_height", "pier_wheel_height", 14.72, 4.86, -90),
        P("wheel_rules", "document", 14.925, 4.56, -90, 1.66, text="pier_wheel/rules", standing=True, fixed=True),
        P("wheel_oil_log", "document", 14.618, 7.12, -90, 0.64, text="pier_wheel/oil_log", standing=True),

        P("wheel_slide", "pier_wheel_slide", SX, SZ),
        P("wheel_slide_landing", "pier_wheel_landing", LAND, -8.12),
        P("wheel_slide_rack", "pier_wheel_mat_rack", 11.38, -7.72),
        sign("wheel_slide_foot_sign", 14.85, -7.99, 0, 1.45, "LIGHTHOUSE\nSLIDE", 1.7, 0.75, small="STARTS UP ON THE STARLIGHT DECK", board="pier_wall_navy"),
        *on(3, P("wheel_slide_gate", "pier_wheel_slide_gate", SX, -7.78), P("wheel_slide_mats", "pier_wheel_mat_pile", SX + 1.75, -7.5),
            P("wheel_slide_height", "pier_wheel_height", SX - 1.5, -7.72)),
        sign("wheel_slide_sign", SX, -7.72, 0, 2.3, "LIGHTHOUSE SLIDE", 2.15, 0.54, 3, small="DOWN TO LEVEL 35. ELBOWS IN.", chase=3.0),
    ]
    lights = [
        Lt("wheel_gate_light", 15.6, Z, 3.0, (0.3, 0.3), 1.3, 6, WARM, panel=False),
        Lt("wheel_low_light", 17.4, 2.0, 1.2, (0.3, 0.3), 0.6, 5, ROSE, panel=False),
        *on(1, Lt("wheel_mid_light", 15.6, Z, 3.4, (0.3, 0.3), 1.0, 7, WARM, panel=False)),
        *on(3, Lt("wheel_top_light", 16.4, Z, 4.6, (0.3, 0.3), 0.9, 7, WARM, panel=False), Lt("wheel_slide_top_light", SX, -8.6, 3.4, (0.3, 0.3), 0.8, 5, WARM, panel=False)),
        Lt("wheel_ladder_light", SX, SZ, 2.35, (0.1, 0.1), 0.7, 3, WARM, panel=False),
        *on(1, Lt("wheel_shaft_light", SX, SZ, 1.5, (0.1, 0.1), 0.6, 3.2, WARM, panel=False)), *on(2, Lt("wheel_shaft_light_2", SX, SZ, 1.5, (0.1, 0.1), 0.6, 3.2, WARM, panel=False)),
        Lt("wheel_slide_foot_light", 11.2, -7.4, 3.2, (0.2, 0.2), 1.0, 5.5, WARM, panel=False), *on(1, Lt("wheel_slide_side_light", 10.2, -8.6, 3.3, (0.2, 0.2), 0.8, 5, SEA, panel=False)),
    ]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "gate", "level": 35, "at": [12.2, 1.67, 7.6], "yaw": -72, "pitch": 8},
    {"name": "side", "level": 37, "at": [13.9, 1.67, 12.4], "yaw": -40, "pitch": -6},
    {"name": "under", "level": 35, "at": [14.4, 1.67, 11.5], "yaw": -40, "pitch": 32},
    {"name": "board", "level": 35, "at": [13.9, 1.67, 6.2], "yaw": -90, "pitch": 0},
    {"name": "deck", "level": 38, "at": [12.6, 1.67, 3.2], "yaw": -115, "pitch": 0},
    {"name": "ride", "level": 35, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/WheelRide/Seat", "use": True},
    {"name": "lighthouse", "level": 38, "at": [13.6, 1.67, -5.3], "yaw": 14, "pitch": 6},
    {"name": "slide_mid", "level": 37, "at": [9.0, 1.67, -7.2], "yaw": -40, "pitch": -4},
    {"name": "slide_foot", "level": 35, "at": [10.6, 1.67, -5.4], "yaw": -22, "pitch": 4},
    {"name": "lantern", "level": 38, "at": [9.0, 1.67, -7.4], "yaw": -45, "pitch": 6},
    {"name": "climb", "level": 35, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/WheelSlide/Ladder", "use": True},
    {"name": "slide_ride", "level": 38, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/WheelSlide/Seat", "use": True},
    {"name": "ladder", "level": 35, "at": [12.7, 1.67, -10.4], "yaw": 0, "pitch": 30},
]
