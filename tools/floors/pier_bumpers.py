"""Little Lightning, the bumper cars on level 36, and the Tea Party on level 38. Both fill
the room behind the elevator on their storey. Their moving parts are game/props/pier/bumpers_*.gd.

The numbers below repeat what the scripts expect: the steel floor's middle, height and size
(PierBumpersRide, PierBumpersRink) and the turning table's (PierBumpersTea).
"""
from math import cos, pi, radians, sin

from pier_kit import *

RINK = (0, -11.55) # The middle of the steel floor, which is 12.6 by 6.3 m.
GROUND, NET = 0.1, 3.0
EDGE = (6.42, 3.28) # Fence and posts.
TABLE = (0, -10.6) # The middle of the turning table, 7.5 m across.
CREAMY, TIN = RUSTY["cream"], RUSTY["teal"]
RUBBER, STEEL = "#262321 r0.95", "#77736b r0.5 m0.6"
WIRE = "#2b2826 r0.8"


def loop(half, r, y, steps=7):
    """A path round a rectangle with round corners."""
    pts = []
    for cx, cz, a in ((half[0] - r, half[1] - r, 0), (-half[0] + r, half[1] - r, 90), (-half[0] + r, -half[1] + r, 180), (half[0] - r, -half[1] + r, 270)):
        pts += [[cx + r * cos(radians(a + 90 * i / steps)), y, cz + r * sin(radians(a + 90 * i / steps))] for i in range(steps + 1)]
    return pts + pts[:2]


def circle(r, y, steps=48):
    return [[r * cos(2 * pi * i / steps), y, r * sin(2 * pi * i / steps)] for i in range(steps + 2)]


def rink():
    """The steel floor with its curb, and the posts and joists that hold the wire net."""
    parts = [
        b(12.86, 0.088, 6.56, 0, 0, 0, "pier_boards_dark"), b(12.6, 0.012, 6.3, 0, GROUND - 0.012, 0, "pier_bumpers_floor"),
        s(12.8, 0.1, 6.5, 0, 0, 0, "none"),
        tube(loop((6.19, 3.04), 1.1, 0.2), 0.1, RUBBER, sides=8), tube(loop((6.21, 3.06), 1.12, 0.36), 0.085, RUBBER, sides=8),
        tube(loop((6.22, 3.07), 1.13, 0.475), 0.045, RUSTY["coral"], sides=8), tube(loop((6.105, 2.955), 1.015, 0.285), 0.014, "#b3aa93 r0.95", sides=5),
    ]
    posts = [(x, EDGE[1]) for x in (-EDGE[0], -2.14, 2.14, EDGE[0])] + [(x, -EDGE[1] + 0.14) for x in (-EDGE[0], -2.14, 2.14, EDGE[0])]
    for i, (x, z) in enumerate(posts):
        parts += [cyl(0.09, 3.12, x, 0, z, TIN), lathe([[0.1, 0], [0.1, 0.03], [0.07, 0.06], [0.06, 0.16], [0.045, 0.18]], x, 0, z, CREAMY, sides=14),
                  lathe([[0.045, 0], [0.075, 0.03], [0.085, 0.09], [0.05, 0.1]], x, 2.86, z, CREAMY, sides=14), hit(0.1, 2.9, 0.1, x, 0, z)]
        inward = -1 if z > 0 else 1
        parts.append(tube([[0, 2.45, 0], [0, 2.7, 0.1 * inward], [0, 2.94, 0.36 * inward]], 0.018, CREAMY, x=x, z=z))
        # Enamel lamps look down on the floor. The one at the back has lost its bulb.
        lx, lz = x * 0.985 if abs(x) < 3 else x - (0.34 if x > 0 else -0.34), z + 0.42 * inward
        parts += [tube([[0, 0, 0], [0, 0.1, 0]], 0.008, WIRE, x=lx, y=2.88, z=lz), lathe([[0.15, 0], [0.145, 0.02], [0.05, 0.085], [0.028, 0.13], [0, 0.135]], lx, 2.75, lz, "#5b7d76 r0.5", sides=18),
                  lathe([[0.138, 0.003], [0.046, 0.075], [0, 0.076]][::-1], lx, 2.75, lz, "#cfc3a4 r0.6", sides=18), sph(0.07, 0.085, 0.07, lx, 2.735, lz, DEAD_BULB if i == 5 else BULB, sides=10)]
    for z in (-EDGE[1] + 0.14, EDGE[1]):
        parts += [b(12.94, 0.13, 0.08, 0, 3.02, z, TIN), b(12.94, 0.025, 0.12, 0, 3.15, z, CREAMY)]
    for x in (-EDGE[0], EDGE[0]):
        parts += [b(0.08, 0.13, 6.4, x, 3.02, 0.07, TIN), b(0.12, 0.025, 6.4, x, 3.15, 0.07, CREAMY)]
    for i in range(1, 6): # Joists, and iron straps the other way.
        parts.append(b(0.045, 0.09, 6.4, -EDGE[0] + i * EDGE[0] / 3, 3.012, 0.07, RUSTY["iron"]))
    for z in (-1.55, 0.05, 1.65):
        parts.append(b(12.8, 0.012, 0.035, 0, 3.006, z, RUSTY["iron"]))
    # Porcelain knobs carry the current in, and the cable sags to them.
    for x in (-1.9, -0.9, 0.1, 1.1):
        parts.append(lathe([[0.03, 0], [0.034, 0.02], [0.018, 0.035], [0.034, 0.05], [0.028, 0.07]], x, 3.17, -EDGE[1] + 0.14, "#cfc3a4 r0.4", sides=12))
    parts.append(tube([[x, 3.24 - (0.05 if k % 2 else 0), 0] for k, x in enumerate((-1.9, -1.4, -0.9, -0.4, 0.1, 0.6, 1.1, 1.6, 2.14))], 0.012, WIRE, z=-EDGE[1] + 0.14, sides=6))
    # What sixty years left in the corners: a hubcap, a flat glove, tickets.
    parts += [lathe([[0.1, 0], [0.095, 0.012], [0.05, 0.022], [0.03, 0.034], [0, 0.038]], -6.06, GROUND, -2.86, STEEL, sides=20), b(0.05, 0.002, 0.03, 6.05, GROUND, 2.87, "#b06a5a r0.95", turn=[0, 30, 0]), b(0.05, 0.002, 0.03, 5.98, GROUND, 2.93, "#b06a5a r0.95", turn=[0, 74, 0])]
    return parts


def fascia(length, n):
    """The painted boards round the edge of the net, with a scalloped tin edge. Faces +Z."""
    colors = [CORAL, "#cdc0a4 r0.95"]
    parts = [b(length, 0.36, 0.035, 0, 3.02, 0, WALL["cream"]), b(length + 0.04, 0.05, 0.06, 0, 3.37, 0.005, CORAL), b(length, 0.03, 0.05, 0, 3.0, 0.005, CORAL), *scallops(length, 3.01, 0.0, colors, 0.17, 0.32)]
    count = round(length / 0.86)
    for i in range(count): # A row of faded bolts of lightning
        x = -length / 2 + length * (i + 0.5) / count
        if (i + n) % 6 != 4: # One has fallen off here and there.
            parts.append(prism([[0.035, 0.24], [-0.07, 0.1], [-0.012, 0.1], [-0.045, 0.0], [0.07, 0.145], [0.012, 0.145]], 0.012, x, 3.075, 0.022, [TEAL, BUTTER][i % 2], turn=[0, 0, -12]))
    return parts


def booth_():
    """The operator's desk under its own little roof. It stands against a wall and faces +Z."""
    parts = [
        s(1.56, 0.9, 0.46, 0, 0, -0.08, WALL["teal"]), b(1.6, 0.09, 0.5, 0, 0, -0.08, NAVY), b(1.6, 0.05, 0.5, 0, 0.88, -0.08, CREAM),
        b(1.42, 0.025, 0.4, 0, 1.04, 0.115, "#7a6d58 r0.85", turn=[70, 0, 0]), b(1.5, 0.05, 0.05, 0, 0.93, 0.19, CREAM), b(1.5, 0.05, 0.05, 0, 1.23, 0.045, CREAM),
        b(1.5, 0.3, 0.03, 0, 0.92, -0.06, WALL["teal"]), b(1.56, 1.18, 0.03, 0, 0.93, -0.3, WALL["cream"]),
        b(1.9, 0.03, 0.78, 0, 2.27, 0.02, "pier_canvas_teal", turn=[12, 0, 0]), *scallops(1.88, 2.2, 0.41, [TEAL, "#cdc0a4 r0.95"], 0.16, 0.235), b(1.7, 0.2, 0.04, 0, 2.18, -0.29, WALL["cream"]),
        cyl(0.14, 0.012, 0.62, 2.13, 0.1, GOLD), lathe([[0.072, 0], [0.068, 0.012], [0.045, 0.05], [0.028, 0.075], [0, 0.085]], 0.62, 2.05, 0.1, GOLD, sides=18),
        # Fuses, a mug ring and an oilcan on the shelf
        b(0.42, 0.3, 0.07, -0.38, 1.5, -0.25, RUSTY["iron"]), *[cyl(0.035, 0.03, -0.51 + i * 0.09, 1.62, -0.205, "#cfc3a4 r0.4", turn=[90, 0, 0]) for i in range(4)],
        tube([[0, 0, 0], [0.01, 0.25, 0.0], [0, 0.45, 0]], 0.012, WIRE, x=-0.38, y=1.8, z=-0.26), b(0.5, 0.025, 0.16, 0.42, 1.5, -0.21, WOOD),
        lathe([[0.045, 0], [0.045, 0.06], [0.012, 0.11], [0.008, 0.13], [0.005, 0.22]], 0.3, 1.525, -0.21, STEEL, sides=14), lathe([[0.034, 0], [0.037, 0.08], [0.033, 0.08], [0.03, 0.01], [0, 0.01]], 0.5, 1.525, -0.2, "#d3c8ae r0.5", sides=14),
    ]
    for x in (-0.76, 0.76):
        parts += [b(0.05, 1.35, 0.05, x, 0.93, 0.18, CREAM), b(0.05, 1.35, 0.05, x, 0.93, -0.28, CREAM)]
    return parts


def bench():
    """Slats on curled iron legs, for people who only came to watch."""
    parts = []
    for i in range(4):
        parts.append(b(1.5, 0.028, 0.085, 0, 0.43, -0.15 + i * 0.1, "#7d7264 r0.9" if i == 2 else CREAMY))
    for i in range(3):
        parts.append(b(1.5, 0.085, 0.024, 0, 0.56 + i * 0.115, -0.215 - i * 0.022, "pier_wall_coral" if i != 1 else CREAMY, turn=[-11, 0, 0]))
    for x in (-0.62, 0.62):
        parts += [tube([[0, 0, 0.24], [0, 0.06, 0.19], [0, 0.3, 0.16], [0, 0.42, 0.17]], 0.018, WIRE, x=x), tube([[0, 0, -0.26], [0, 0.2, -0.2], [0, 0.42, -0.18], [0, 0.88, -0.275]], 0.018, WIRE, x=x), tube([[0, 0.415, -0.2], [0, 0.415, 0.18]], 0.014, WIRE, x=x),
                  tube([[0, 0.62, -0.21], [0, 0.66, 0.0], [0, 0.62, 0.14], [0, 0.42, 0.18]], 0.014, WIRE, x=x)]
    return parts + [hit(1.5, 0.46, 0.5, 0, 0, 0), hit(1.5, 0.45, 0.1, 0, 0.45, -0.24)]


def board():
    """The rusty frame of the scoreboard. bumpers_board.gd puts the numbers on."""
    parts = [b(3.1, 0.82, 0.05, 0, 0, 0.025, RUSTY["iron"]), b(3.2, 0.06, 0.09, 0, -0.03, 0.04, RUSTY["coral"]), b(3.2, 0.06, 0.09, 0, 0.8, 0.04, RUSTY["coral"])]
    parts += [b(0.06, 0.86, 0.09, x, -0.02, 0.04, RUSTY["coral"]) for x in (-1.57, -0.49, 0.49, 1.57)]
    for x in (-0.98, 0.0, 0.98):
        for i in (-1, 0, 1):
            parts += [b(0.245, 0.37, 0.014, x + i * 0.258, 0.235, 0.058, "#24211e r0.75"), b(0.245, 0.004, 0.003, x + i * 0.258, 0.418, 0.0665, "#0d0c0b r1")]
    return parts + [sph(0.03, 0.03, 0.02, x, y, 0.088, STEEL, sides=6) for x in (-1.57, -0.49, 0.49, 1.57) for y in (0.06, 0.4, 0.74)]


def spares():
    """Old rubber rings off the cars, and a wheel that waits for one more spring."""
    parts = []
    for i in range(4):
        dx, dz = (0.02, -0.03, 0.03, 0)[i], (0, 0.03, -0.02, 0.02)[i]
        parts.append(tube([[dx + x, 0, dz + z] for x, _, z in loop((0.34, 0.34), 0.3, 0, 5)], 0.07, [RUBBER, "#302c29 r0.95"][i % 2], y=0.07 + i * 0.135))
    parts += [tube(circle(0.158, 0, 20), 0.0125, "#cfc0a0 r0.8", x=0.05, y=0.57), tube([[-0.15, 0, 0], [0.15, 0, 0]], 0.008, STEEL, x=0.05, y=0.565), tube([[0, 0, -0.15], [0, 0, 0.15]], 0.008, STEEL, x=0.05, y=0.565)]
    return parts + [hit(0.82, 0.6, 0.82, 0, 0, 0)]


# --- The Tea Party

GATE = 45 # Degrees from south toward east.


def out(deg, r, y=0.0):
    """A place around the table: 0 is south and 90 is east."""
    return r * sin(radians(deg)), y, r * cos(radians(deg))


def tea():
    """The low round fence with its gate, and the ring and ropes that hold the canvas."""
    r, parts = 4.02, []
    for k in range(24):
        a = k * 15
        w = 2 * r * sin(pi / 24)
        x, _, z = out(a, r * cos(pi / 24))
        t = [0, a, 0]
        rail_, bar = ("#8a7c69 r0.95", "#8a7c69 r0.95") if k == 17 else (CREAMY, TIN)
        parts += [b(w + 0.01, 0.055, 0.05, x, 0.93, z, rail_, turn=t), b(w, 0.05, 0.045, x, 0.12, z, rail_, turn=t), b(w, 1.0, 0.06, x, 0, z, "none", solid=True, turn=t)]
        n = 7
        for i in range(n):
            u = -w / 2 + w * (i + 0.5) / n
            if (k, i) in ((8, 2), (20, 4)): # Missing
                continue
            bx, bz = x + u * cos(radians(a)), z - u * sin(radians(a))
            parts.append(b(0.022, 0.77, 0.022, bx, 0.165, bz, bar, turn=t))
        px, _, pz = out(a + 7.5, r)
        tall = 1.28 if k in (2, 3) else 1.02
        parts += [b(0.075, tall, 0.075, px, 0, pz, CREAMY, turn=[0, a + 7.5, 0]), sph(0.12, 0.12, 0.12, px, tall - 0.01, pz, GOLD, sides=10)]
    # A deck round the turning edge hides its wheels.
    parts.append(lathe([[3.98, 0], [3.98, 0.045], [3.84, 0.05], [3.84, 0]], 0, 0, 0, "pier_boards_dark", sides=72))
    # The post the lever stands on
    g, s_ = out(GATE, 1), (cos(radians(GATE)), -sin(radians(GATE)))
    px, pz = g[0] * 4.12 + s_[0] * 0.92, g[2] * 4.12 + s_[1] * 0.92
    parts += [b(0.2, 0.98, 0.18, px, 0, pz, WALL["coral"], solid=True, turn=[0, GATE, 0]), b(0.24, 0.04, 0.22, px, 0.96, pz, CREAM, turn=[0, GATE, 0]), b(0.26, 0.08, 0.24, px, 0, pz, NAVY, turn=[0, GATE, 0])]
    # Canvas: a hoop, a crown and sixteen ropes.
    parts += [tube(circle(4.0, 0), 0.026, CREAMY, y=3.92), lathe([[0.36, 0], [0.38, 0.04], [0.3, 0.09], [0.14, 0.13], [0.1, 0.2], [0.04, 0.24]], 0, 4.94, 0, GOLD, sides=24)]
    for k in range(16):
        a = 90 - k * 22.5
        path = []
        for i in range(9):
            t = i / 8
            path.append([*out(a, 0.3 + 3.7 * t)[:1], 4.98 + (3.92 - 4.98) * t ** 0.8 - 0.015, out(a, 0.3 + 3.7 * t)[2]])
        parts.append(tube(path, 0.007, "#a89a7c r0.95", sides=5))
        if k % 2 == 0:
            parts.append(tube([list(out(a, 4.0, 3.92)), list(out(a, 4.0, 5.2))], 0.007, WIRE, sides=5))
    return parts


LANTERNS = [ # x, z, the top's height, size and color
    (-6.5, -13.4, 3.6, 1.0, 0), (-5.2, -14.1, 4.0, 0.8, 1), (-6.9, -10.7, 4.1, 0.85, 2), (-5.5, -11.9, 4.5, 0.7, 0), (-6.4, -6.0, 3.4, 1.0, 1), (-4.6, -5.7, 3.9, 0.75, 2),
    (6.5, -13.4, 3.5, 1.0, 2), (5.1, -14.0, 4.2, 0.75, 0), (6.9, -11.2, 3.9, 0.85, 1), (5.6, -11.8, 4.5, 0.7, 2), (6.4, -6.0, 3.4, 1.0, 0), (4.7, -5.6, 4.1, 0.75, 1), (-1.9, -5.6, 4.0, 0.7, 0), (1.7, -5.7, 3.7, 0.7, 3)]


def lanterns():
    """Paper lanterns on strings. The paper has gone brown, and one has only its ribs. Origin in the room's middle."""
    papers = ["#d9a25c r0.95 g0.85", "#c2604a r0.95 g0.7", "#cdbd92 r0.95 g0.8", "#8b7f69 r0.95"]
    parts = []
    for x, z, y, size, color in LANTERNS:
        z += 10
        r, h = 0.23 * size, 0.38 * size
        ribs = 9
        parts += [tube([[0, 0, 0], [0.01, (5.2 - y) / 2, 0], [0, 5.2 - y, 0]], 0.004, WIRE, x=x, y=y, z=z, sides=4), cyl(0.2 * size, 0.018, x, y - 0.02, z, WIRE), cyl(0.2 * size, 0.018, x, y - h - 0.02, z, WIRE)]
        if color < 3:
            pts = []
            for i in range(ribs * 2 + 1): # Folds between the wires
                a = -pi / 2 * 0.76 + pi * 0.76 * i / (ribs * 2)
                pts.append([r * cos(a) - (0.0 if i % 2 else 0.012), h / 2 + h / 2 * sin(a) / sin(pi * 0.38)])
            parts.append(lathe(pts, x, y - h, z, papers[color], sides=18))
        else:
            for i in range(1, ribs):
                a = -pi / 2 * 0.76 + pi * 0.76 * i / ribs
                parts.append(tube(circle(r * cos(a), h / 2 + h / 2 * sin(a), 16), 0.002, WIRE, x=x, y=y - h, z=z, sides=4))
            parts.append(b(0.16, 0.13, 0.002, x + 0.03, y - h - 0.08, z + 0.1, papers[3], turn=[12, 20, 30]))
        parts.append(tube([[0, 0, 0], [0.006, 0.07, 0], [0, 0.15, 0]], 0.008 * size, "#8f4a3c r0.95", x=x, y=y - h - 0.17, z=z, sides=5))
    return parts


def parlor_chair(x, z, yaw, small=1.0, pushed=0.0):
    """An ice cream parlor chair of bent wire, facing `yaw` as a sitter would: 0 is +Z."""
    c, s0 = cos(radians(yaw)), sin(radians(yaw))
    k = small

    def at(p):
        px, py, pz = p[0] * k, p[1] * k, p[2] * k
        return [px * c + pz * s0, py, -px * s0 + pz * c]

    iron = RUSTY["cream"]
    parts = [lathe([[0.17 * k, 0], [0.19 * k, 0.012], [0.185 * k, 0.03], [0.14 * k, 0.034], [0, 0.026]], x, 0.44 * k, z, "#8d4a3d r0.8", sides=22), tube([at(p) for p in circle(0.18, 0.435, 20)], 0.008, iron, x=x, z=z, sides=6)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(tube([at(p) for p in ([sx * 0.13, 0.435, sz * 0.12], [sx * 0.15, 0.3, sz * 0.14], [sx * 0.145, 0.12, sz * 0.14], [sx * 0.19, 0, sz * 0.18])], 0.009, iron, x=x, z=z, sides=6))
    parts.append(tube([at(p) for p in circle(0.15, 0.14, 16)], 0.006, iron, x=x, z=z, sides=5))
    heart = [[0.13, 0.435, -0.13], [0.165, 0.62, -0.18], [0.185, 0.78, -0.215], [0.15, 0.89, -0.235], [0.07, 0.9, -0.24], [0, 0.82, -0.23], [-0.07, 0.9, -0.24], [-0.15, 0.89, -0.235], [-0.185, 0.78, -0.215], [-0.165, 0.62, -0.18], [-0.13, 0.435, -0.13]]
    parts.append(tube([at(p) for p in heart], 0.01, iron, x=x, z=z, sides=6))
    curl = [[0, 0.82, -0.23], [0.05, 0.72, -0.205], [0.075, 0.62, -0.185], [0.03, 0.54, -0.165], [0, 0.6, -0.175], [-0.03, 0.54, -0.165], [-0.075, 0.62, -0.185], [-0.05, 0.72, -0.205], [0, 0.82, -0.23]]
    parts.append(tube([at(p) for p in curl], 0.007, iron, x=x, z=z, sides=5))
    return parts + [hit(0.36 * k, 0.46 * k, 0.36 * k, x, 0, z), b(0.36 * k, 0.45 * k, 0.05, *[v + o for v, o in zip(at([0, 0, -0.19]), (x, 0.45 * k, z))], "none", solid=True, turn=[0, yaw, 0])]


def tea_table(chairs, r=0.36, h=0.74, small=1.0):
    """A little round table on one iron leg, under a cloth that has been washed too often."""
    cloth, trim = "#c9bda0 r0.98", "#9c5a4c r0.98"
    parts = [lathe([[0.0, 0.0], [r, 0.0], [r + 0.012, -0.008 + 0.0]][::-1] if False else [[r + 0.014, 0], [r + 0.012, 0.012], [r, 0.02], [0, 0.021]], 0, h - 0.021, 0, cloth, sides=36), cyl(0.05, h - 0.03, 0, 0, 0, RUSTY["cream"]), hit(r * 1.5, h, r * 1.5, 0, 0, 0)]
    flaps = 14
    for i in range(flaps): # The cloth hangs in folds, longer at the corners.
        a = 360 * i / flaps
        drop = 0.2 + 0.05 * (i % 2)
        w = 2 * (r + 0.02) * sin(pi / flaps) + 0.02
        x, z = (r + 0.018 + 0.008 * (i % 2)) * sin(radians(a)), (r + 0.018 + 0.008 * (i % 2)) * cos(radians(a))
        parts += [prism([[-w / 2, drop], [w / 2, drop], [w / 2 + 0.012, 0.03], [w / 4, 0], [-w / 4, 0], [-w / 2 - 0.012, 0.03]], 0.004, x, h - drop - 0.004, z, cloth, turn=[0, a, 0]),
                  b(w * 0.9, 0.012, 0.005, x * 1.003, h - drop + 0.035, z * 1.003, trim, turn=[0, a, 0])]
    for i in range(3):
        a = radians(120 * i + 20)
        parts.append(tube([[0.02 * sin(a), 0.2, 0.02 * cos(a)], [0.1 * sin(a), 0.16, 0.1 * cos(a)], [0.18 * sin(a), 0.05, 0.18 * cos(a)], [0.27 * sin(a), 0.012, 0.27 * cos(a)]], 0.014, RUSTY["cream"], sides=6))
    seats = []
    for yaw, away in chairs: # `yaw` is where the chair stands, seen from the table.
        x, z = away * sin(radians(yaw)), away * cos(radians(yaw))
        parts += parlor_chair(x, z, yaw + 180, small)
        seats.append({"at": [rn(x), rn(0.475 * small), rn(z)], "yaw": yaw + 180, "size": [0.42, 0.9, 0.42]})
    return prop(parts, merge=True, seats=seats)


def shelf(length):
    """A plate rail with hooks under it, to hang on a wall."""
    parts = [b(length, 0.022, 0.17, 0, 0, 0.085, WALL["cream"]), b(length, 0.03, 0.012, 0, 0.022, 0.155, GOLD), b(length, 0.09, 0.02, 0, -0.09, 0.01, WALL["cream"]), b(length, 0.016, 0.012, 0, 0.2, 0.012, CREAM)]
    n = round(length / 1.2)
    for i in range(n + 1):
        x = -length / 2 + 0.05 + (length - 0.1) * i / n
        parts.append(prism([[0, 0.0], [0.0, 0.16], [0.15, 0.16], [0.13, 0.12], [0.05, 0.08], [0.02, 0.0]], 0.022, x, -0.16, 0.01, CREAM, turn=[0, -90, 0]))
    return parts


def cake():
    """A tea trolley with the cake nobody cut. Faces +Z."""
    parts = [s(1.3, 0.03, 0.52, 0, 0.87, 0, WALL["cream"]), b(1.34, 0.05, 0.02, 0, 0.88, 0.26, CORAL), b(1.34, 0.05, 0.02, 0, 0.88, -0.26, CORAL), b(1.24, 0.02, 0.46, 0, 0.34, 0, WOOD), hit(1.3, 0.87, 0.5, 0, 0, 0)]
    for x in (-0.62, 0.62):
        for z in (-0.23, 0.23):
            parts += [b(0.035, 0.84, 0.035, x, 0.05, z, RUSTY["cream"]), cyl(0.1, 0.022, x, 0.0, z, RUBBER, turn=[0, 0, 90])]
            parts[-1]["at"][1] = 0.04
    parts += [tube([[0, 0, -0.22], [0.1, 0.08, -0.22], [0.1, 0.08, 0.22], [0, 0, 0.22]], 0.012, GOLD, x=0.66, y=0.88)]
    # The stand and three tiers that have slumped to one side.
    stand, icing, shade, rose = "#cfc6ac r0.35", "#cbbd9a r0.9", "#a8946c r0.95", "#a56a5e r0.95"
    parts += [lathe([[0.1, 0], [0.095, 0.012], [0.03, 0.03], [0.025, 0.05], [0.06, 0.062], [0.215, 0.07], [0.222, 0.078], [0.0, 0.076]], 0, 0.9, 0, stand, sides=32)]
    y = 0.976
    for tier, (r, h, dx) in enumerate(((0.165, 0.085, 0.0), (0.115, 0.08, 0.008), (0.07, 0.07, 0.02))):
        parts += [lathe([[r - 0.004, 0], [r, 0.01], [r, h - 0.018], [r - 0.006, h - 0.005], [r - 0.02, h], [0, h + 0.002]], dx, y, 0, icing, sides=30)]
        n = round(r * 95)
        for i in range(n): # Piping round the foot, and drips from the top edge
            a = 2 * pi * i / n
            parts.append(sph(0.021, 0.018, 0.021, dx + (r + 0.002) * cos(a), y + 0.008, (r + 0.002) * sin(a), icing if i % 3 else shade, sides=7))
            if i % 2 == 0:
                d = 0.02 + 0.018 * ((i * 7) % 5) / 4
                parts.append(sph(0.017, d * 1.6, 0.012, dx + r * cos(a), y + h - d, r * sin(a), icing, sides=6))
        for i in range(3 + tier % 2): # Sugar roses
            a = 0.6 + tier + 2 * pi * i / (3 + tier % 2)
            if (tier, i) == (1, 1):
                continue
            rx, rz = dx + (r - 0.016) * cos(a), (r - 0.016) * sin(a)
            if tier < 2:
                parts += [sph(0.032, 0.022, 0.032, rx, y + h, rz, rose, sides=8), sph(0.017, 0.016, 0.017, rx, y + h + 0.012, rz, "#8a5148 r0.95", sides=6)]
        y += h
    # Two small candles and a crack where the top slid
    parts += [cyl(0.006, 0.05, 0.03, y, 0.012, "#b39a8a r0.7"), cyl(0.006, 0.034, 0.008, y, -0.018, "#8c9a94 r0.7"), b(0.09, 0.0015, 0.004, 0.03, y + 0.0015, 0.0, "#4d3c28 r1", turn=[0, 34, 0])]
    parts += [b(0.16, 0.004, 0.022, 0.42, 0.901, 0.1, STEEL, turn=[0, 24, 0]), b(0.09, 0.012, 0.018, 0.52, 0.9, 0.055, "#3a2c22 r0.6", turn=[0, 24, 0]), b(0.3, 0.012, 0.3, 0.05, 0.36, 0, "#b9ad92 r0.95"), b(0.28, 0.01, 0.29, 0.06, 0.372, 0.01, "#c5b99c r0.95", turn=[0, 5, 0])]
    return prop(parts, merge=True, script="pier/bumpers_cake")


PROPS = {
    "pier_bumpers_rink": prop(rink(), merge=True, script="pier/bumpers_ride"),
    "pier_bumpers_fascia_long": prop(fascia(12.94, 0)), "pier_bumpers_fascia_short": prop(fascia(6.5, 3)),
    "pier_bumpers_fringe": prop([], script="pier/bumpers_fringe"),
    "pier_bumpers_fence_long": prop(fence(5.85)), "pier_bumpers_fence_short": prop(fence(6.3)), "pier_bumpers_gate": prop(gate(1.12) + [hit(1.12, 1.05, 0.06, 0, 0, 0)]),
    "pier_bumpers_booth": prop(booth_(), script="pier/bumpers_booth"), "pier_bumpers_board": prop(board(), script="pier/bumpers_board"),
    "pier_bumpers_bench": prop(bench(), seats=[{"at": [x, 0.46, 0], "size": [0.72, 0.95, 0.5]} for x in (-0.37, 0.37)]),
    "pier_bumpers_spares": prop(spares()), "pier_bumpers_height": prop([], script="pier/bumpers_height"),
    "pier_bumpers_tea": prop(tea(), merge=True, script="pier/bumpers_tea"), "pier_bumpers_lanterns": prop(lanterns()),
    "pier_bumpers_tea_table": tea_table([(-60, 0.62), (110, 0.6)]), "pier_bumpers_tea_small": tea_table([(150, 0.6)], 0.3, 0.56, 0.78),
    "pier_bumpers_tea_set": prop([], script="pier/bumpers_tea_set"), "pier_bumpers_tea_shelf": prop(shelf(5.6), script="pier/bumpers_tea_shelf"),
    "pier_bumpers_cake": cake(),
}


def place():
    x, z = RINK
    tx, tz = TABLE
    cars = [
        P("bumpers_rink", "pier_bumpers_rink", x, z),
        P("bumpers_fascia_south", "pier_bumpers_fascia_long", x, z + EDGE[1] + 0.06), P("bumpers_fascia_east", "pier_bumpers_fascia_short", x + EDGE[0] + 0.06, z + 0.05, 90), P("bumpers_fascia_west", "pier_bumpers_fascia_short", x - EDGE[0] - 0.06, z + 0.05, -90),
        P("bumpers_fringe_south", "pier_bumpers_fringe", x, z + EDGE[1] + 0.1, 0, 3.4, length=12.8), P("bumpers_fringe_east", "pier_bumpers_fringe", x + EDGE[0] + 0.1, z + 0.05, 90, 3.4, length=6.4), P("bumpers_fringe_west", "pier_bumpers_fringe", x - EDGE[0] - 0.1, z + 0.05, -90, 3.4, length=6.4),
        P("bumpers_fence_a", "pier_bumpers_fence_long", x - 3.49, z + EDGE[1]), P("bumpers_fence_b", "pier_bumpers_fence_long", x + 3.49, z + EDGE[1]), P("bumpers_gate", "pier_bumpers_gate", x, z + EDGE[1]),
        P("bumpers_fence_c", "pier_bumpers_fence_short", x - EDGE[0], z + 0.05, -90), P("bumpers_fence_d", "pier_bumpers_fence_short", x + EDGE[0], z + 0.05, 90),
        P("bumpers_sign", "pier_sign", 0, z + EDGE[1] + 0.13, 0, 2.93, text="LITTLE LIGHTNING", small="ELECTRIC MOTOR CARS  -  DRIVE ONE YOURSELF", width=3.9, height=0.76, chase=2.0),
        P("bumpers_booth", "pier_bumpers_booth", 5.0, -5.5, 180), P("bumpers_board", "pier_bumpers_board", 0, -5.1, 180, 2.0),
        P("bumpers_bench_a", "pier_bumpers_bench", 1.15, -5.45, 180), P("bumpers_bench_b", "pier_bumpers_bench", -4.6, -5.45, 180), P("bumpers_spares", "pier_bumpers_spares", -7.35, -5.62, 20),
        P("bumpers_height", "pier_bumpers_height", 1.0, z + EDGE[1] + 0.09, 0),
        P("bumpers_no_bumping", "pier_sign", -4.6, -5.1, 180, 1.55, text="NO BUMPING", small="BY ORDER OF THE MANAGEMENT", width=1.7, height=0.5, bulbs=False, board="pier_wall_navy"),
        P("bumpers_note", "document", 3.62, -5.12, 180, 1.5, text="pier_bumpers/cars", standing=True),
    ]
    cups = [
        P("bumpers_tea", "pier_bumpers_tea", tx, tz), P("bumpers_lanterns", "pier_bumpers_lanterns", 0, -10),
        P("bumpers_tea_sign_east", "pier_sign", tx + 4.07, tz, 90, 3.28, text="THE TEA PARTY", small="SIX CUPS  -  ONE POT", width=2.7, height=0.72, chase=2.0),
        P("bumpers_tea_sign_west", "pier_sign", tx - 4.07, tz, -90, 3.28, text="THE TEA PARTY", small="SIX CUPS  -  ONE POT", width=2.7, height=0.72, chase=2.0),
        P("bumpers_table_a", "pier_bumpers_tea_table", -6.6, -6.1), P("bumpers_set_a", "pier_bumpers_tea_set", -6.6, -6.1, 0, 0.74, pattern=1),
        P("bumpers_table_b", "pier_bumpers_tea_table", 6.6, -6.1, 200), P("bumpers_set_b", "pier_bumpers_tea_set", 6.6, -6.1, 200, 0.74, pattern=5),
        P("bumpers_table_c", "pier_bumpers_tea_table", 6.5, -13.5, 90), P("bumpers_set_c", "pier_bumpers_tea_set", 6.5, -13.5, 90, 0.74, pattern=0),
        P("bumpers_table_d", "pier_bumpers_tea_small", -6.6, -13.4), P("bumpers_set_d", "pier_bumpers_tea_set", -6.57, -13.5, 0, 0.56, pattern=4, warm=True),
        P("bumpers_place_card", "document", -6.72, -13.27, 25, 0.59, text="pier_bumpers/place", standing=True),
        P("bumpers_shelf", "pier_bumpers_tea_shelf", 0, -5.08, 180, 1.85), P("bumpers_cake", "pier_bumpers_cake", 7.5, -11.4, -90),
        P("bumpers_tea_rules", "pier_sign", -7.9, -11.6, 90, 1.5, text="DO NOT POUR\\nFOR YOURSELF".replace("\\n", "\n"), small="THE POT WILL COME ROUND", width=1.5, height=0.8, bulbs=False, board="pier_wall_teal"),
        P("bumpers_tea_note", "document", 7.9, -12.75, -90, 1.5, text="pier_bumpers/cups", standing=True),
    ]
    lights = on(1, Lt("bumpers_arena", -3.3, z, 2.8, (0.3, 0.3), 1.5, 6.5, WARM, panel=False, rep=(2, 1, 6.6, 0)), Lt("bumpers_walk", -3.6, -6.5, 3.2, (0.2, 0.2), 0.9, 5.5, WARM, panel=False, rep=(2, 1, 7.2, 0)))
    lights += on(3, Lt("bumpers_tea_pot", 0, tz, 3.8, (0.4, 0.4), 1.5, 6.0, WARM, panel=False), Lt("bumpers_tea_corners", -6.4, -13.2, 3.3, (0.3, 0.3), 0.9, 5.0, ROSE, panel=False, rep=(2, 2, 12.8, 7.0)))
    return {"props": on(1, *cars) + on(3, *cups), "lights": lights}


VIEWS = [
    {"name": "west_way", "level": 36, "at": [-9.0, 1.67, -7.4], "yaw": -72, "pitch": -4},
    {"name": "walk", "level": 36, "at": [4.4, 1.67, -7.0], "yaw": 48, "pitch": -10},
    {"name": "cars", "level": 36, "at": [-1.2, 1.67, -7.95], "yaw": 6, "pitch": -26},
    {"name": "face", "level": 36, "at": [-3.0, 1.15, -11.2], "yaw": -78, "pitch": -14, "fov": 60},
    {"name": "booth", "level": 36, "at": [4.8, 1.67, -7.1], "yaw": 184, "pitch": -12},
    {"name": "board", "level": 36, "at": [-1.4, 1.67, -7.9], "yaw": 196, "pitch": 3},
    {"name": "driving", "level": 36, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/BumpersRink/Seat", "use": True},
    {"name": "tea_east", "level": 38, "at": [7.6, 1.67, -8.6], "yaw": 78, "pitch": 4},
    {"name": "tea_gate", "level": 38, "at": [3.7, 1.67, -7.1], "yaw": 38, "pitch": -6},
    {"name": "tea_corner", "level": 38, "at": [-5.2, 1.67, -12.3], "yaw": 52, "pitch": -26},
    {"name": "tea_table", "level": 38, "at": [-5.7, 1.5, -7.0], "yaw": 134, "pitch": -28},
    {"name": "tea_cake", "level": 38, "at": [6.4, 1.6, -11.2], "yaw": -90, "pitch": -28},
    {"name": "tea_shelf", "level": 38, "at": [1.6, 1.67, -6.1], "yaw": 160, "pitch": 6},
    {"name": "tea_riding", "level": 38, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/BumpersTea/Seat", "use": True},
]
