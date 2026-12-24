"""The boxing room and the studio, the north rooms of level 18.

Boxing is ink with orange, the studio sky and maple. The scripts are in
game/props/gym/ring_*.gd and the sounds in tools/audio/gym_ring.py.
"""
from gym_kit import *

S = "gym/ring_"
SAND, ROPE = "#e6dcc4 r0.92", "#f1ece0 r0.75"
WEST, SOUTH, EAST, NORTH = -7.9, -5.1, 7.9, -14.85 # Faces of the walls, and of the one between:
BETWEEN_W, BETWEEN_E = 0.4, 0.6
RING = (-4.9, -12.0)
GATE = -0.6


def arch(outer, inner, depth, x, y, z, mat, a0=0, a1=180, n=28):
    """A band of a circle standing on a wall."""
    pts = arc(0, 0, outer, a0, a1, n) + (arc(0, 0, inner, a1, a0, n) if inner else [])
    return prism(pts, depth, x, y, z, mat)


# ---- Boxing

def platform():
    p = [s(4.8, 0.5, 4.8, 0, 0, 0, INK),
         b(4.72, 0.022, 4.72, 0, 0.5 - 0.004, 0, SAND, r=0.008),
         b(4.84, 0.05, 4.84, 0, 0.43, 0, ORANGE, r=0.012), b(4.83, 0.03, 4.83, 0, 0.0, 0, WHITE)]
    for x in (-1, 1): # Lapping seams of the canvas.
        p.append(b(0.01, 0.002, 4.6, x * 0.8, 0.5175, 0, "#cbbfa3 r0.9"))
    for x, z, pad in ((-1, -1, WHITE), (1, 1, ORANGE), (1, -1, WHITE), (-1, 1, COBALT)):
        cx, cz = x * 2.2, z * 2.2
        p += [cyl(0.09, 1.35, cx, 0.5, cz, CHROME, solid=True), sph(0.1, 0.06, 0.1, cx, 1.83, cz, CHROME)]
        turn = [0, {(-1, -1): 45, (1, 1): 225, (1, -1): -45, (-1, 1): 135}[(x, z)], 0]
        p.append(b(0.24, 0.98, 0.09, cx - x * 0.085, 0.82, cz - z * 0.085, pad, r=0.035, turn=turn))
        for y in (0.42, 0.8, 1.18): # Turnbuckles.
            p.append(cyl(0.05, 0.05, cx - x * 0.05, 0.475 + y, cz - z * 0.05, CHROME))
    # Steps, and the ramp that feet really use.
    for i in range(2):
        d = 0.36
        p.append(b(1.1, 0.17 * (2 - i), d, GATE, 0, 2.4 + d * (i + 0.5) + 0.0, INK, r=0.012))
        p.append(b(1.06, 0.008, d - 0.05, GATE, 0.17 * (2 - i), 2.4 + d * (i + 0.5), "gym_rubber"))
        p.append(b(1.1, 0.03, 0.012, GATE, 0.17 * (2 - i) - 0.035, 2.4 + d * (i + 1) + 0.002, ORANGE))
    p.append(b(1.1, 0.1, 1.118, GATE, 0.1553, 2.8776, "none", turn=[26.565, 0, 0], solid=True))
    return prop(p)


def bench(long, top, legs=CHROME):
    p = [s(long, 0.07, 0.36, 0, 0.38, 0, top, r=0.03), hit(long - 0.1, 0.38, 0.3, 0, 0, 0)]
    for x in (-long / 2 + 0.25, long / 2 - 0.25):
        p.append(tube([[0, 0.012, -0.15], [0, 0.36, -0.15], [0, 0.372, -0.13], [0, 0.372, 0.13], [0, 0.36, 0.15], [0, 0.012, 0.15]], 0.014, legs, x, 0, 0))
        p += [cyl(0.05, 0.012, x, 0, z, BLACK) for z in (-0.15, 0.15)]
    n = max(1, round(long / 0.75))
    seats = [{"at": [rn((i + 0.5) * long / n - long / 2), 0.45, 0], "yaw": 0, "size": [rn(long / n - 0.02), 0.6, 0.4]} for i in range(n)]
    return prop(p, seats=seats)


def ring_light():
    p = []
    for side in (-1, 1):
        p += [b(3.5, 0.2, 0.05, 0, 0, side * 1.72, INK, r=0.02), b(0.05, 0.2, 3.5, side * 1.72, 0, 0, INK, r=0.02),
              b(3.5, 0.2, 0.05, 0, 0, side * 1.36, INK, r=0.02), b(0.05, 0.2, 2.77, side * 1.36, 0, 0, INK, r=0.02),
              b(3.51, 0.05, 0.056, 0, 0.02, side * 1.72, ORANGE), b(0.056, 0.05, 3.51, side * 1.72, 0.02, 0, ORANGE)]
        for x in (-1, 1):
            p.append(cyl(0.012, 0.6, x * 1.54, 0.18, side * 1.54, CHROME))
    return prop(p)


def desk():
    p = [s(1.35, 0.035, 0.62, 0, 0.7, 0, WHITE, r=0.012), b(1.352, 0.012, 0.622, 0, 0.711, 0, INK), hit(1.3, 0.7, 0.5, 0, 0, -0.04)]
    for x in (-0.6, 0.6):
        p.append(tube([[0, 0.012, -0.27], [0, 0.68, -0.27], [0, 0.69, 0.25], [0, 0.012, 0.27]], 0.015, CHROME, x, 0, 0))
    p += [b(0.4, 0.34, 0.5, 0.36, 0.35, -0.02, INK, r=0.015)]
    for y in (0.36, 0.53):
        p += [b(0.37, 0.15, 0.012, 0.36, y, 0.234, WHITE, r=0.005), tube([[-0.06, 0, 0], [-0.055, 0.0, 0.02], [0.055, 0.0, 0.02], [0.06, 0, 0]], 0.004, CHROME, 0.36, y + 0.09, 0.24)]
    # A cup of pencils, tape, a folded towel.
    p += [lathe([[0, 0], [0.036, 0], [0.038, 0.09], [0.034, 0.09], [0.034, 0.01]], -0.55, 0.735, -0.18, ORANGE)]
    for i, (dx, dz, c) in enumerate(((0.01, 0.0, YELLOW), (-0.012, 0.01, YELLOW), (0.0, -0.014, COBALT))):
        p.append(cyl(0.007, 0.17, -0.55 + dx, 0.745, -0.18 + dz, c, turn=[8 * (i - 1), 0, 9 * (1 - i)]))
    for i in range(2):
        p.append(lathe([[0.022, 0], [0.042, 0], [0.042, 0.028], [0.022, 0.028]], -0.42, 0.735 + i * 0.029, -0.2, WHITE))
    p += [b(0.3, 0.03, 0.2, 0.46, 0.735, -0.15, WHITE, r=0.012), b(0.3, 0.03, 0.196, 0.46, 0.762, -0.15, ORANGE, r=0.012)]
    return prop(p)


def chair(color):
    p = [s(0.44, 0.05, 0.42, 0, 0.42, 0.01, color, r=0.022), s(0.42, 0.3, 0.04, 0, 0.58, -0.225, color, r=0.018, turn=[-9, 0, 0]), hit(0.38, 0.42, 0.38, 0, 0, 0)]
    for x in (-0.2, 0.2):
        p.append(tube([[0, 0.012, 0.2], [0, 0.4, 0.17], [0, 0.415, 0.1], [0, 0.415, -0.17], [0, 0.44, -0.2], [0, 0.86, -0.255]], 0.011, CHROME, x))
        p.append(tube([[0, 0.012, -0.23], [0, 0.415, -0.14]], 0.011, CHROME, x))
    return prop(p, seats=[{"at": [0, 0.47, 0.02], "yaw": 0, "size": [0.5, 0.95, 0.5]}])


def speed_drum():
    y, z = 1.9, 0.44 # The swivel of ring_speed_bag.gd.
    p = [lathe([[0, 0], [0.33, 0], [0.33, 0.045], [0, 0.045]], 0, y + 0.025, z, "maple", sides=48), lathe([[0, 0], [0.34, 0], [0.34, 0.05], [0, 0.05]], 0, y + 0.07, z, INK, sides=48), b(0.6, 0.6, 0.05, 0, y - 0.28, 0.025, "maple", r=0.01),
         cyl(0.07, 0.02, 0, y + 0.006, z, CHROME), b(0.34, 0.36, 0.02, -0.56, 1.5, 0.01, INK, r=0.01), b(0.34, 0.012, 0.022, -0.56, 1.655, 0.01, ORANGE)]
    for x in (-0.22, 0.22):
        p.append(b(0.05, 0.05, 0.72, x, y + 0.12, 0.38, INK))
        p.append(tube([[0, 0, 0], [0, 0.36, 0.5]], 0.014, CHROME, x, y - 0.24, 0.05))
    return prop(p, script=S + "speed_bag")


def scale():
    p = [s(0.4, 0.07, 0.52, 0, 0, 0.1, WHITE, r=0.02), b(0.34, 0.012, 0.36, 0, 0.066, 0.14, "gym_rubber"), s(0.09, 1.34, 0.05, 0, 0.05, -0.12, WHITE, r=0.012),
         b(0.03, 0.05, 0.12, 0, 1.36, -0.05, CHROME), b(0.2, 0.05, 0.02, 0, 1.2, -0.09, INK, r=0.006), b(0.06, 0.05, 0.02, 0.24, 1.37, 0.0, CHROME),
         tube([[0, 0, 0], [0, 0.42, 0], [0.06, 0.46, 0]], 0.007, CHROME, 0, 1.38, -0.12), b(0.02, 0.012, 0.2, 0.06, 1.84, -0.04, CHROME)]
    return prop(p, script=S + "scale")


def tape_board():
    p = [b(1.0, 1.3, 0.02, 0, -0.65, 0, WHITE, r=0.008), b(1.0, 0.22, 0.026, 0, 0.42, 0, INK, r=0.008), b(1.0, 0.02, 0.026, 0, 0.395, 0, ORANGE)]
    for i in range(7):
        p.append(b(0.9, 0.003, 0.0225, 0, 0.268 - i * 0.135, 0, INK))
    return prop(p, script=S + "tape")


def timer():
    p = [b(1.02, 0.56, 0.1, 0, 2.08, 0.05, INK, r=0.03), b(0.7, 0.26, 0.012, 0, 2.17, 0.104, "#0c1220 r0.3", r=0.004), b(1.03, 0.025, 0.104, 0, 2.105, 0.05, ORANGE),
         cyl(0.02, 0.8, 0, 1.33, 0.012, CHROME), b(0.13, 0.19, 0.045, 0, 1.2, 0.022, WHITE, r=0.012)]
    for x in (-0.36, -0.2, -0.04):
        p.append(lathe([[0.072, 0], [0.072, 0.02], [0.064, 0.02], [0.064, 0]], x, 2.52 - 0.01, 0.1, CHROME, turn=[90, 0, 0]))
    return prop(p, script=S + "timer")


def hooks(count, step):
    long = count * step
    p = [b(long, 0.12, 0.022, 0, -0.06, 0.011, INK, r=0.008), b(long, 0.012, 0.0235, 0, -0.045, 0.011, ORANGE)]
    for i in range(count):
        x = (i + 0.5) * step - long / 2
        p.append(tube([[0, 0.02, 0], [0, 0.01, 0.045], [0, 0.0, 0.06], [0, 0.03, 0.075]], 0.006, CHROME, x, -0.01, 0.02))
    return prop(p)


def wall_shelf(long, deep=0.2):
    p = [b(long, 0.022, deep, 0, -0.022, deep / 2, "maple", r=0.006)]
    for x in (-long / 2 + 0.12, long / 2 - 0.12):
        p.append(b(0.02, 0.1, deep - 0.05, x, -0.12, (deep - 0.05) / 2, CHROME, r=0.004))
    return prop(p)


def bag_rail():
    p = [b(0.1, 0.09, 5.6, 0, 3.655, 0, INK), b(0.13, 0.014, 5.6, 0, 3.645, 0, ORANGE)]
    for z in (-1.9, 0, 1.9):
        p += [b(0.16, 0.03, 0.16, 0, 3.625, z, CHROME, r=0.008), cyl(0.04, 0.03, 0, 3.6, z, CHROME)]
    return prop(p)


def bucket():
    return prop([lathe([[0, 0], [0.105, 0], [0.13, 0.25], [0.138, 0.255], [0.134, 0.262], [0.122, 0.25], [0.1, 0.015], [0, 0.015]], 0, 0, 0, STEEL, sides=28),
                 tube([[-0.13, 0.24, 0], [-0.1, 0.16, 0.1], [0, 0.12, 0.135], [0.1, 0.16, 0.1], [0.13, 0.24, 0]], 0.004, CHROME),
                 lathe([[0.1175, 0], [0.122, 0.04]], 0, 0.13, 0, ORANGE, sides=28)], script=S + "bucket", merge=True)


def jar():
    glass = "#cfe3ea r0.08 a0.28"
    return prop([lathe([[0, 0], [0.052, 0], [0.056, 0.012], [0.056, 0.13], [0.046, 0.155], [0.046, 0.17]], 0, 0, 0, glass, sides=28),
                 lathe([[0.049, 0], [0.05, 0.002], [0.05, 0.016], [0, 0.017]], 0, 0.168, 0, INK), b(0.034, 0.001, 0.004, 0, 0.1852, 0, BLACK),
                 lathe([[0.0565, 0], [0.0568, 0.002], [0.0568, 0.05], [0.0565, 0.052]], 0, 0.05, 0, WHITE, sides=28)], script=S + "jar", merge=False)


def stripes(long, *bands):
    """Flat color along a wall: (bottom, height, paint)."""
    return prop([b(long, h, 0.008, 0, y, 0.004, mat) for y, h, mat in bands])


BANDS = ((2.5, 0.07, ORANGE), (2.61, 0.5, INK), (3.15, 0.07, ORANGE))

# ---- The studio


def sun():
    p = []
    for i, (r, mat) in enumerate(((2.35, SKY), (2.0, WHITE), (1.75, SKY), (1.4, WHITE), (1.2, SKY), (0.85, WHITE), (0.68, YELLOW))):
        p.append(arch(r, 0, 0.006 + i * 0.003, 0, 0, 0.003 + i * 0.0015, mat))
    return prop(p + [b(7.2, 0.07, 0.03, 0, -0.07, 0.015, "maple")])


def cabinet():
    p = [s(2.0, 0.6, 0.42, 0, 0.1, 0, WHITE, r=0.02), b(1.9, 0.1, 0.34, 0, 0, 0, INK), b(2.02, 0.03, 0.44, 0, 0.7, 0, "maple", r=0.01)]
    for x in (-0.66, 0, 0.66):
        p += [b(0.62, 0.52, 0.014, x, 0.14, 0.212, WHITE, r=0.006), cyl(0.045, 0.016, x + (0.24 if x < 0.1 else -0.24), 0.4, 0.222, SKY, turn=[90, 0, 0])]
    for x in (-0.76, 0.76): # Loudspeakers.
        p += [b(0.3, 0.46, 0.26, x, 0.73, 0, WHITE, r=0.03), b(0.25, 0.41, 0.012, x, 0.755, 0.13, "#2a2d33 r0.95", r=0.03),
              lathe([[0.075, 0], [0.085, 0.006], [0.085, 0.012], [0.02, 0.004], [0, 0.012]], x, 0.84, 0.136, SKY, turn=[90, 0, 0]),
              lathe([[0.03, 0], [0.034, 0.006], [0, 0.012]], x, 1.08, 0.136, SKY, turn=[90, 0, 0])]
    return prop(p)


def reels():
    p = [b(0.62, 0.52, 0.2, 0, 0, 0, WHITE, r=0.02), b(0.58, 0.48, 0.012, 0, 0.02, 0.1, STEEL, r=0.006), b(0.56, 0.028, 0.004, 0, 0.154, 0.108, INK)]
    for i in range(5):
        p.append(b(0.045, 0.026, 0.02, -0.21 + i * 0.05 - 0.02, 0.05, 0.112, (ORANGE if i == 4 else WHITE), r=0.004))
    for x in (-0.05, 0.05):
        p.append(b(0.08, 0.05, 0.004, x, 0.092, 0.108, "#f8f2dc r0.4 g0.35"))
    p += [cyl(0.035, 0.03, 0.17 + 0.05 * i, 0.055, 0.115, CHROME, turn=[90, 0, 0]) for i in range(2)]
    p += [cyl(0.02, 0.03, x, 0.19, 0.115, CHROME, turn=[90, 0, 0]) for x in (-0.09, 0.0, 0.09)]
    p.append(b(0.13, 0.05, 0.03, 0, 0.215, 0.115, INK, r=0.008))
    return prop(p, script=S + "reels")


def metronome():
    side = [[-0.055, 0], [0.055, 0], [0.026, 0.235], [-0.026, 0.235]]
    return prop([prism(side, 0.085, 0, 0, 0, WHITE), b(0.125, 0.016, 0.11, 0, 0, 0, INK, r=0.005), b(0.03, 0.17, 0.004, 0, 0.055, 0.043, SKY)], script=S + "metronome", merge=True)


def side_table():
    return prop([cyl(0.62, 0.025, 0, 0.5, 0, "maple", solid=True), cyl(0.06, 0.48, 0, 0.02, 0, CHROME), lathe([[0, 0], [0.2, 0], [0.2, 0.012], [0.04, 0.03], [0, 0.03]], 0, 0, 0, WHITE), hit(0.4, 0.5, 0.4, 0, 0, 0)])


def fountain():
    p = [lathe([[0, 0], [0.12, 0], [0.165, 0.03], [0.17, 0.045], [0.16, 0.045], [0.12, 0.018], [0, 0.014]], 0, 0, 0, COBALT, sides=32),
         cyl(0.31, 0.004, 0, 0.032, 0, "#a9d4ea r0.05 a0.6")]
    for w, y, h in ((0.152, 0.02, 0.06), (0.116, 0.075, 0.05), (0.08, 0.122, 0.04)):
        p.append(sph(w, h, w, 0, y, 0, "#e9e6dd r0.45"))
    return prop(p, script=S + "fountain", merge=False)


def incense():
    return prop([b(0.24, 0.008, 0.045, 0, 0, 0, "maple", r=0.003), cyl(0.0035, 0.19, 0.02, 0.045, 0, "#4a3527 r0.9", turn=[0, 0, 68]), cyl(0.0042, 0.004, 0.11, 0.0835, 0, "#ff7a3a r0.9 g2", turn=[0, 0, 68]),
                 b(0.05, 0.002, 0.02, 0.07, 0.008, 0, "#b9b2a6 r1")], merge=True)


def cubby():
    p = [s(2.0, 0.03, 0.42, 0, 0.9, 0, "maple", r=0.008), b(1.98, 0.86, 0.02, 0, 0.04, -0.195, WHITE), b(1.94, 0.04, 0.36, 0, 0, 0, INK), b(1.98, 0.025, 0.4, 0, 0.04, 0, WHITE), hit(1.98, 0.88, 0.4, 0, 0.01, 0)]
    for x in (-0.98, -0.33, 0.33, 0.98):
        p.append(b(0.025, 0.86, 0.4, x, 0.04, 0, WHITE))
    p.append(b(0.64, 0.02, 0.38, 0, 0.47, 0, WHITE))
    tints = (SKY, ORANGE, WHITE, COBALT, SKY, YELLOW)
    for i in range(6): # Spare mats, ends out.
        x, y = -0.655 + (i % 2 - 0.5) * 0.17 + (i // 2 % 2) * 0.04, 0.066 + (i // 2) * 0.145
        t = tints[i]
        p += [cyl(0.145, 0.36, x, y + 0.0725 - 0.18, 0, t, turn=[90, 0, 0])]
        p += [lathe([[r, 0], [r + 0.006, 0.002], [r + 0.012, 0]], x, y + 0.0715, 0.18, INK, turn=[90, 0, 0], sides=20) for r in (0.016, 0.036, 0.054)]
    for i, t in enumerate((SKY, WHITE, SKY)): # Cushions.
        p.append(b(0.5, 0.12, 0.34, 0.655, 0.07 + i * 0.125, 0, t, r=0.05))
    for i in range(2):
        p.append(b(0.3, 0.09, 0.15, -0.14 + 0.29 * i, 0.066, 0.05, ("#4a4e57 r0.95", SKY)[i], r=0.012)) # Foam blocks.
    return prop(p)


def cushion(color):
    return prop([b(0.44, 0.15, 0.44, 0, 0, 0, color, r=0.07), cyl(0.03, 0.01, 0, 0.144, 0, WHITE)], seats=[{"at": [0, 0.15, 0], "yaw": 0, "size": [0.48, 0.24, 0.48]}], merge=True)


def barre():
    p = []
    for y, z in ((1.02, 0.28), (0.8, 0.2)):
        p.append(cyl(0.042, 5.6, 0, y - 2.8, z, "maple", turn=[0, 0, 90]))
    for x in (-2.6, -0.87, 0.87, 2.6):
        p += [tube([[0, 0.0, 0.16], [0, 0.72, 0.16], [0, 0.8, 0.2], [0, 1.02, 0.28]], 0.013, CHROME, x), cyl(0.16, 0.012, x, 0, 0.16, CHROME)]
    p.append(hit(5.6, 1.0, 0.1, 0, 0, 0.2))
    return prop(p, script=S + "barre")


def mirror_frame(w, h, n, mat="maple"):
    """Edges and joints of a mirror `w` by `h`, whose middle is the origin."""
    p = [b(w + 0.08, 0.04, 0.03, 0, h / 2, 0.005, mat), b(w + 0.08, 0.04, 0.03, 0, -h / 2 - 0.04, 0.005, mat)]
    p += [b(0.04, h, 0.03, x * (w / 2 + 0.02), -h / 2, 0.005, mat) for x in (-1, 1)]
    p += [b(0.006, h, 0.004, w * i / n - w / 2, -h / 2, 0.002, "#6d767c r0.3 m0.8") for i in range(1, n)]
    return prop(p)


def bowl_table():
    return prop([s(1.7, 0.03, 0.5, 0, 0.31, 0, "maple", r=0.012), hit(1.6, 0.31, 0.44, 0, 0, 0)] +
                [b(0.06, 0.31, 0.44, x, 0, 0, WHITE, r=0.012) for x in (-0.72, 0.72)] + [b(0.4, 0.002, 0.3, 0.62, 0.3405, 0.02, SKY)], script=S + "bowls")


def gong_frame():
    top, half = 1.76, 0.56
    p = [tube([[-half, 0.02, 0], [-half, top - 0.12, 0], [-half + 0.035, top - 0.035, 0], [-half + 0.12, top, 0], [half - 0.12, top, 0], [half - 0.035, top - 0.035, 0], [half, top - 0.12, 0], [half, 0.02, 0]], 0.024, WHITE, sides=14)]
    for x in (-half, half):
        p.append(b(0.06, 0.03, 0.56, x, 0, 0, WHITE, r=0.012))
    p.append(tube([[0, 0, 0], [0.05, 0.01, 0.03], [0.09, 0.0, 0.03]], 0.006, CHROME, half - 0.02, 0.96, 0.02))
    p.append(hit(1.1, 1.7, 0.1, 0, 0, 0))
    return prop(p, script=S + "gong")


def peg_board():
    return prop([b(0.34, 0.1, 0.022, 0, 1.6, 0.011, "maple", r=0.008)] + [cyl(0.03, 0.16, x, 1.62 - 0.08, 0.1, CHROME, turn=[90, 0, 0]) for x in (-0.06, 0.06)], script=S + "hoops", merge=True)


wprops("gym_ring", {
    "gym_ring_platform": platform(),
    "gym_ring_ropes": prop([], script=S + "ring"),
    "gym_ring_gerald": prop([hit(0.5, 1.7, 0.4, 0, 0, 0)], script=S + "gerald"),
    "gym_ring_light": ring_light(),
    "gym_ring_corner_stool": prop([cyl(0.32, 0.05, 0, 0.43, 0, ORANGE), cyl(0.33, 0.02, 0, 0.42, 0, CHROME), hit(0.26, 0.44, 0.26, 0, 0, 0)] +
        [tube([[0, 0.43, 0], [x, 0.008, z]], 0.011, CHROME) for x in (-0.14, 0.14) for z in (-0.14, 0.14)] + [lathe([[0.125, 0], [0.133, 0.006], [0.125, 0.012]], 0, 0.17, 0, CHROME)],
        seats=[{"at": [0, 0.48, 0], "yaw": 0, "size": [0.42, 0.62, 0.42]}]),
    "gym_ring_bucket": bucket(),
    "gym_ring_table": prop([s(1.2, 0.03, 0.44, 0, 0.7, 0, WHITE, r=0.01), b(1.202, 0.01, 0.442, 0, 0.71, 0, ORANGE), hit(1.1, 0.7, 0.36, 0, 0, 0)] +
        [tube([[x, 0.01, z], [x, 0.7, z]], 0.014, CHROME) for x in (-0.54, 0.54) for z in (-0.17, 0.17)] + [b(0.34, 0.035, 0.24, 0.38, 0.73, 0, WHITE, r=0.014), b(0.34, 0.035, 0.236, 0.38, 0.763, 0, ORANGE, r=0.014)]),
    "gym_ring_bell": prop([b(0.3, 0.022, 0.24, 0, 0, 0, "maple", r=0.006), cyl(0.03, 0.05, 0, 0.02, 0, CHROME)], script=S + "bell"),
    "gym_ring_bag": prop([], script=S + "bag"),
    "gym_ring_bag_rail": bag_rail(),
    "gym_ring_speed_drum": speed_drum(),
    "gym_ring_double_ball": prop([lathe([[0, 0], [0.12, 0], [0.12, 0.008], [0.03, 0.03], [0, 0.03]], 0, 0, 0, INK), cyl(0.1, 0.05, 0, 3.7, 0, CHROME)], script=S + "double_ball"),
    "gym_ring_medicine_ball": prop([], script=S + "ball"),
    "gym_ring_ball": prop([], script=S + "ball"),
    "gym_ring_timer": timer(),
    "gym_ring_skipping": prop([b(0.14, 0.14, 0.02, 0, 1.6, 0.01, INK, r=0.008), tube([[0, 0.02, 0], [0, 0.01, 0.05], [0, 0.035, 0.065]], 0.007, CHROME, 0, 1.63, 0.015)], script=S + "rope"),
    "gym_ring_scale": scale(),
    "gym_ring_tape_board": tape_board(),
    "gym_ring_desk": desk(),
    "gym_ring_chair": chair(ORANGE),
    "gym_ring_jar": jar(),
    "gym_ring_stopwatch": prop([cyl(0.062, 0.014, 0, 0, 0, CHROME), cyl(0.056, 0.0152, 0, 0, 0, WHITE), cyl(0.01, 0.014, 0, 0.0, -0.037, CHROME, turn=[90, 0, 0])], script=S + "stopwatch", merge=True),
    "gym_ring_bench_boxing": bench(2.6, VINYL_ORANGE),
    "gym_ring_bench_studio": bench(1.5, "#7fb9e0 r0.4"),
    "gym_ring_hooks_gloves": hooks(3, 0.44),
    "gym_ring_hook_one": hooks(1, 0.14),
    "gym_ring_wall_shelf": wall_shelf(0.62),
    "gym_ring_takes": prop([], script=S + "takes"),
    "gym_ring_picture": prop([], script=S + "picture"),
    "gym_ring_mirror": prop([], script=S + "mirror"),
    "gym_ring_mirror_frame_small": mirror_frame(1.7, 1.9, 2, INK),
    "gym_ring_mirror_frame_wall": mirror_frame(6.2, 2.2, 5),
    "gym_ring_stripes_south": stripes(8.2, *BANDS),
    "gym_ring_stripes_west": stripes(9.7, *BANDS),
    "gym_ring_stripes_studio": stripes(9.7, (2.62, 0.4, SKY), (3.08, 0.07, SKY)),
    "gym_ring_sun": sun(),
    "gym_ring_cabinet": cabinet(),
    "gym_ring_reels": reels(),
    "gym_ring_metronome": metronome(),
    "gym_ring_side_table": side_table(),
    "gym_ring_fountain": fountain(),
    "gym_ring_incense": incense(),
    "gym_ring_cubby": cubby(),
    "gym_ring_cushion_sky": cushion("#7fb9e0 r0.95"),
    "gym_ring_cushion_white": cushion("#f1ece0 r0.95"),
    "gym_ring_barre": barre(),
    "gym_ring_bowls": bowl_table(),
    "gym_ring_gong": gong_frame(),
    "gym_ring_mat": prop([], script=S + "mat"),
    "gym_ring_hoops": peg_board(),
    "gym_ring_steps": prop([], script=S + "steps"),
    "gym_ring_lights": prop([], script=S + "lights"),
    "gym_ring_corner_trim": prop([b(0.12, 3.75, 0.12, 0, 0, 0, "gym_wall")]),
    "gym_ring_dimmer": prop([b(0.13, 0.22, 0.012, 0, -0.1, 0.006, WHITE, r=0.005), b(0.136, 0.226, 0.006, 0, -0.103, 0.003, CHROME, r=0.003)], script=S + "dimmer", merge=True),
})

rx, rz = RING
UP = 0.518 # The canvas.
PICTURES = "res://art/textures/gym_ring/"
RAIL_X = -1.15


def N(id, *args, **more):
    return P("ring_" + id, *args, **more)


def picture(id, x, z, yaw, y, name, size=(0.6, 0.9), frame=None):
    return N(id, "gym_ring_picture", x, z, yaw, y=y, texture=PICTURES + name + ".jpg", size=list(size), **({"frame": frame} if frame else {}))


PROPS = [
    N("platform", "gym_ring_platform", rx, rz),
    N("ropes", "gym_ring_ropes", rx, rz, gate=GATE),
    N("light_frame", "gym_ring_light", rx, rz, y=3.17),
    N("gerald", "gym_ring_gerald", rx + 0.35, rz - 0.35, y=UP),
    N("stool_orange", "gym_ring_corner_stool", rx + 1.72, rz + 1.72, 225, y=UP),
    N("stool_white", "gym_ring_corner_stool", rx - 1.72, rz - 1.72, 45, y=UP),
    N("bucket", "gym_ring_bucket", rx + 1.18, rz + 1.86, 180, y=UP),
    N("table", "gym_ring_table", rx + 1.45, rz + 2.68),
    N("bell", "gym_ring_bell", rx + 1.2, rz + 2.68, y=0.73),
    N("bag_rail", "gym_ring_bag_rail", RAIL_X, -11.75),
    N("bag_heavy", "gym_ring_bag", RAIL_X, -13.65),
    N("bag_meter", "gym_ring_bag", RAIL_X, -11.75, dial=True, leather="#e4572e", band="#f1ece0", radius=0.2),
    N("bag_pear", "gym_ring_bag", RAIL_X, -9.85, pear=True, leather="#1c2b4a", band="#e4572e", radius=0.17, length=1.0),
    N("bench", "gym_ring_bench_boxing", 0.18, -12.6, -90),
    N("glove_hooks", "gym_ring_hooks_gloves", BETWEEN_W, -13.0, -90, y=1.76),
    *[N(f"gloves_{i + 1}", "gym_ring_takes", BETWEEN_W - 0.02, -13.44 + i * 0.44, -90, y=1.76, color=c) for i, c in enumerate(("#e4572e r0.34", "#1c2b4a r0.34", "#f1ece0 r0.4"))],
    N("wrap_shelf", "gym_ring_wall_shelf", BETWEEN_W, -11.85, -90, y=1.45),
    *[N(f"wraps_{i + 1}", "gym_ring_takes", BETWEEN_W - 0.1, -12.0 + i * 0.3, -90, y=1.45, what="wraps") for i in range(2)],
    N("timer", "gym_ring_timer", BETWEEN_W, -10.3, -90),
    N("medicine_ball", "gym_ring_medicine_ball", 0.08, -10.85, heavy=True, radius=0.16, color="#1c2b4a r0.55"),
    N("medicine_ball_2", "gym_ring_medicine_ball", 0.12, -9.2, heavy=True, radius=0.14, color="#e4572e r0.55"),
    N("desk", "gym_ring_desk", -7.05, SOUTH - 0.33, 180),
    N("chair", "gym_ring_chair", -7.15, SOUTH - 0.95),
    N("jar", "gym_ring_jar", -6.62, SOUTH - 0.3, 180, y=0.735),
    N("stopwatch", "gym_ring_stopwatch", -6.82, SOUTH - 0.46, 170, y=0.735),
    N("note_rooster", "document", -7.1, SOUTH - 0.42, 176, y=0.735, text="gym_ring/rooster"),
    N("note_abel", "document", -7.36, SOUTH - 0.4, 190, y=0.7355, text="gym_ring/abel"),
    N("rules", "document", WEST + 0.012, -5.75, 90, y=1.62, text="gym_ring/rules", standing=True, fixed=True),
    N("scale", "gym_ring_scale", -5.75, SOUTH - 0.2, 180),
    N("tape_board", "gym_ring_tape_board", -4.75, SOUTH - 0.01, 180, y=1.62),
    N("speed_bag", "gym_ring_speed_drum", -3.5, SOUTH, 180),
    N("double_ball", "gym_ring_double_ball", -2.45, SOUTH - 0.75, 180),
    N("skipping_rope", "gym_ring_skipping", -1.75, SOUTH, 180, stand=[-1.1, 0, 1.5]),
    N("mirror_boxing", "gym_ring_mirror", -0.6, SOUTH - 0.012, 180, y=1.3, wide=1.7, high=1.9, dots=300, deep=9.6, aside=8.0, east=0.5),
    N("mirror_boxing_frame", "gym_ring_mirror_frame_small", -0.6, SOUTH - 0.006, 180, y=1.3),
    N("stripes_south", "gym_ring_stripes_south", -3.76, SOUTH, 180),
    N("stripes_west", "gym_ring_stripes_west", WEST, -9.97, 90),
    N("stripes_between", "gym_ring_stripes_west", BETWEEN_W, -9.97, -90),
    N("motto", "raised_letters", -3.76, SOUTH - 0.006, 180, y=2.86, text="PROTECT YOURSELF AT ALL TIMES", height=0.36, depth=0.012, material=WHITE, font="round", spacing=0.03),
    N("motto_west", "raised_letters", WEST + 0.006, -11.9, 90, y=2.86, text="3 ON  1 OFF", height=0.36, depth=0.012, material=WHITE, font="round", spacing=0.06),
    picture("card_gerald", WEST, -13.4, 90, 1.85, "fight_gerald"),
    picture("card_tuesday", WEST, -12.0, 90, 1.85, "fight_tuesday"),
    picture("card_stairs", WEST, -10.6, 90, 1.85, "fight_stairs"),

    N("mirror_studio", "gym_ring_mirror", EAST - 0.012, -11.55, -90, y=1.35, wide=6.2, high=2.2, west=0.5),
    N("mirror_studio_frame", "gym_ring_mirror_frame_wall", EAST - 0.006, -11.55, -90, y=1.35),
    N("corner_trim", "gym_ring_corner_trim", 7.87, -14.88), # The tiles next door show in this corner.
    N("barre", "gym_ring_barre", EAST, -11.55, -90),
    *[N(f"mat_{i + 1}", "gym_ring_mat", 2.55 + i * 1.12, -11.2, color=c, out=o) for i, (c, o) in enumerate((("#f1ece0 r0.9", False), ("#7fb9e0 r0.9", True), ("#1f57b8 r0.9", True), ("#f2b632 r0.9", False)))],
    N("gong", "gym_ring_gong", 1.35, -14.35, 24),
    N("bowls", "gym_ring_bowls", 3.7, -14.2),
    N("cushion_1", "gym_ring_cushion_sky", 2.35, -13.6, 200),
    N("cushion_2", "gym_ring_cushion_white", 5.1, -13.75, 160),
    N("cushion_3", "gym_ring_cushion_sky", 5.75, -14.05, 175),
    N("hoops", "gym_ring_hoops", BETWEEN_E, -12.45, 90),
    N("cubby", "gym_ring_cubby", BETWEEN_E + 0.22, -10.3, 90),
    *[N(f"blanket_{i + 1}", "gym_ring_takes", BETWEEN_E + 0.22, -10.95 + i * 0.6, 90, y=0.93, what="blanket", color=c) for i, c in enumerate(("#7fb9e0 r0.97", "#f2b632 r0.97"))],
    picture("card_breathe", BETWEEN_E, -10.0, 90, 1.88, "studio_breathe", frame="#d9b27c r0.5"),
    N("shoe_hook", "gym_ring_hook_one", BETWEEN_E, -8.95, 90, y=1.7),
    N("shoes", "gym_ring_takes", BETWEEN_E + 0.03, -8.95, 90, y=1.7, what="shoes"),
    N("dimmer", "gym_ring_dimmer", BETWEEN_E, -6.1, 90, y=1.32),
    N("ball_sky", "gym_ring_ball", 6.55, -8.95, 30, elsewhere=[-0.34, 0, -0.22]),
    N("ball_white", "gym_ring_ball", 1.75, -8.95, 10, radius=0.29, color="#f1ece0 r0.45"),
    N("ball_orange", "gym_ring_ball", 7.3, -5.6, 70, radius=0.36, color="#f2b632 r0.42"),
    N("sun", "gym_ring_sun", 4.25, SOUTH, 180, y=0.82),
    N("cabinet", "gym_ring_cabinet", 4.25, SOUTH - 0.24, 180),
    N("reels", "gym_ring_reels", 4.25, SOUTH - 0.24, 180, y=0.73),
    N("metronome", "gym_ring_metronome", 3.82, SOUTH - 0.28, 180, y=0.73),
    N("side_table", "gym_ring_side_table", 2.35, SOUTH - 0.4),
    N("fountain", "gym_ring_fountain", 2.3, SOUTH - 0.38, y=0.525),
    N("incense", "gym_ring_incense", 2.45, SOUTH - 0.6, 160, y=0.525),
    N("timetable", "document", 1.45, SOUTH - 0.012, 180, y=1.62, text="gym_ring/timetable", standing=True, fixed=True),
    N("bench_studio", "gym_ring_bench_studio", 6.15, SOUTH - 0.28, 180),
    picture("card_bend", 7.15, SOUTH, 180, 1.75, "studio_bend", frame="#d9b27c r0.5"),
    N("steps", "gym_ring_steps", 4.05, -7.35, 180),
    N("stripes_studio", "gym_ring_stripes_studio", BETWEEN_E, -9.97, 90),
    N("studio_lights", "gym_ring_lights", 4.25, -10.2),
]

LIGHTS = [
    *[Lt(f"ring_over_{n}", rx + x, rz + z, 3.22, size, 0.7, 7) for n, x, z, size in (("north", 0, -1.54, (2.7, 0.26)), ("south", 0, 1.54, (2.7, 0.26)), ("west", -1.54, 0, (0.26, 2.7)), ("east", 1.54, 0, (0.26, 2.7)))],
    Lt("ring_bags_a", -0.45, -12.7, 3.72, (0.3, 2.2), 0.6, 6), Lt("ring_bags_b", -0.45, -9.7, 3.72, (0.3, 2.2), 0.6, 6),
    Lt("ring_wall_a", -6.2, -6.6, 3.72, (2.2, 0.3), 0.7, 6), Lt("ring_wall_b", -2.6, -6.6, 3.72, (2.2, 0.3), 0.7, 6),
    # The studio's own lamps follow the dimmer. This is only so it is never black.
    Lt("ring_studio_a", 4.25, -12.6, 3.7, e=0.35, r=7, panel=False), Lt("ring_studio_b", 4.25, -7.4, 3.7, e=0.35, r=7, panel=False),
]


def look(name, x, z, yaw, pitch=-6, y=1.67, **more):
    return {"name": "gym_ring_" + name, "level": 18, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


VIEWS = [
    look("in", 0.0, -6.3, 42), look("gerald", -5.3, -10.3, -16, -4, 2.17), look("corner", -2.9, -7.6, 150, -4), look("studio", 1.2, -6.4, -38), look("steps", 4.2, -5.9, 0, -55),
    look("do_punch", 0, 0, 0, station="Generated/Props/RingBagMeter/Station", use=True), look("do_spar", 0, 0, 0, station="Generated/Props/RingGerald/Station", use=True),
    look("do_speed", 0, 0, 0, station="Generated/Props/RingSpeedBag/Station", use=True), look("do_skip", 0, 0, 0, station="Generated/Props/RingSkippingRope/Station", use=True),
    look("do_hoop", 0, 0, 0, station="Generated/Props/RingHoops/Station", use=True), look("do_bowls", 0, 0, 0, station="Generated/Props/RingBowls/Station", use=True),
]
