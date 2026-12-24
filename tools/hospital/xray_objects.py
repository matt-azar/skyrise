"""The films of things: the shelf of curiosities, Walter Pike's collection and the ten boxes."""
from xray_body import round_off, winding_key
from xray_ray import *

WOOD, STEEL, BRASS, GLASS, PAPER, CLOTH = .3, 5.5, 5.0, 1.1, .12, .1


def oval(x, y, rx, ry, a0=0, a1=360, n=48, turn=0):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    out = []
    for q in np.linspace(math.radians(a0), math.radians(a1), n, endpoint=a1 - a0 < 360):
        u, v = rx * math.cos(q), ry * math.sin(q)
        out.append((x + u * c - v * s, y + u * s + v * c))
    return out


def bar(x, y, w, h, turn=0):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return [(x + u * c - v * s, y + u * s + v * c) for u, v in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]


def gear(p, x, y, z, r, teeth, mu=3.2, thick=.12, spokes=4, start=0.0, turn=None):
    if turn is not None:
        p.disc((x, y, z), r, thick, mu, turn, hole=r * .15, teeth=teeth)
        return
    out = []
    for i in range(teeth):
        a = start + i * 2 * math.pi / teeth
        for da, q in ((-.30, .9), (-.16, 1), (.16, 1), (.30, .9)):
            b = a + da * 2 * math.pi / teeth
            out.append((x + r * q * math.cos(b), y + r * q * math.sin(b)))
    holes = []
    if spokes:
        for i in range(spokes):
            a0 = start + i * 2 * math.pi / spokes + .16
            a1 = start + (i + 1) * 2 * math.pi / spokes - .16
            holes.append([(x + r * .74 * math.cos(a), y + r * .74 * math.sin(a)) for a in np.linspace(a0, a1, 9)] + [(x + r * .26 * math.cos(a), y + r * .26 * math.sin(a)) for a in np.linspace(a1, a0, 5)])
    p.cut(out, z, thick, mu, holes=holes)
    p.disc((x, y, z), r * .13, thick * 5, mu)


def screw(p, x, y, z, r=.14, mu=STEEL):
    p.disc((x, y, z), r, .3, mu)
    p.cut(bar(x, y, r * 1.8, r * .3, x * 77 % 180), z, .2, -mu)


# The shelf ----------------------------------------------------------------------------

def movement(p, x, y, z, s=1.0, mu=7.5):
    """Clockwork about 6 cm wide between two brass plates."""
    p.cut(oval(x, y, 3.1 * s, 3.1 * s), z - .9 * s, .1, 1.7, holes=[oval(x + 1.2 * s, y - 1.5 * s, .7 * s, .7 * s), oval(x - 1.6 * s, y + .9 * s, .6 * s, .9 * s)])
    p.cut(oval(x, y, 3.0 * s, 3.0 * s, 20, 200), z + .9 * s, .1, 1.7)
    for a in (40, 130, 215, 305):
        p.disc((x + 2.7 * s * math.cos(math.radians(a)), y + 2.7 * s * math.sin(math.radians(a)), z), .17 * s, 1.8 * s, mu)
    for gx, gy, gz, r, teeth, k in ((0, 0, .2, 1.15, 40, 5), (1.45, .75, -.2, .95, 32, 4), (.85, 1.95, .3, .62, 22, 4), (-.6, 1.75, -.1, .75, 24, 4), (1.85, -.65, .4, .55, 16, 3)):
        gear(p, x + gx * s, y + gy * s, z + gz * s, r * s, teeth, mu, .12, k, gx)
    for sx, turns in ((-1.35, 8), (.95, 7)):
        p.spiral((x + sx * s, y - 1.35 * s, z), .2 * s, 1.15 * s, turns, .035 * s, 14)
        p.disc((x + sx * s, y - 1.35 * s, z), .2 * s, 1.6 * s, mu)
    p.ring((x - 1.7 * s, y + .55 * s, z + .5 * s), .62 * s, .07 * s, STEEL * 1.4)
    p.spiral((x - 1.7 * s, y + .55 * s, z + .5 * s), .08 * s, .34 * s, 5, .014 * s, 20)
    p.wire([(x - 2.3 * s, y + .55 * s, z + .5), (x - 1.1 * s, y + .55 * s, z + .5)], .05 * s, STEEL)


def clock(turn=None, **size):
    p = Plate(21, turn=turn, about=(0, 0, 3), **size)
    z = 3
    p.disc((0, 0, z), 5.6, 4.2, STEEL * .9, hole=5.42)
    p.ring((0, 0, z + 2), 5.5, .2, STEEL * .8)
    p.ring((0, 0, z - 2), 5.45, .13, STEEL * .8)
    p.disc((0, 0, z - 2), 5.4, .07, 2.2)
    p.disc((0, 0, z + 1.7), 5.3, .1, .9)
    for i in range(12):
        a = i * math.pi / 6
        p.cut(bar(4.55 * math.sin(a), 4.55 * math.cos(a), .16, .7, -i * 30), z + 1.8, .12, 5)
    movement(p, 0, -.1, z, 1.2)
    for a, long, w in ((-62, 2.7, .3), (128, 3.9, .22), (18, 2.0, .1)):  # Ten to four, and the alarm.
        r = math.radians(a)
        p.cut([(w * math.cos(r), -w * math.sin(r)), (long * math.sin(r), long * math.cos(r)), (-w * math.cos(r), w * math.sin(r))], z + 1.95, .12, 6)
    for sx in (-1, 1):  # Bells
        lean = sx * 32
        c = np.array([sx * 3.6, 6.5, z])
        up = np.array([math.sin(math.radians(lean)), math.cos(math.radians(lean)), 0])
        p.turned([(0, 2.1), (.12, 2.08), (.5, 1.75), (.85, .95), (1, .12)], c - up * .1, c + up * 1.55, STEEL, wall=.13)
        p.rod(c - up * 1.9, c + up * 1.9, .13, STEEL)
        p.ball(c + up * 1.9, .26, STEEL)
        p.turned([(0, .26), (.3, .3), (1, .5)], (sx * 3.3, -6.7, z), (sx * 2.75, -5.2, z), STEEL * .8)
    p.wire([(.0, 5.2, z), (.1, 6.4, z), (.6, 7.4, z)], .1, STEEL)
    p.ball((.7, 7.6, z), (.42, .34, .34), STEEL)
    p.ring((0, 8.7, z), 1.35, .13, STEEL)
    p.wire([(-2.9, 7.6, z), (0, 10.05, z), (2.9, 7.6, z)], .1, STEEL)
    if not size:
        p.marks("LOST PROPERTY 1", "R")
    return p.finish()


def lock_works(p, x, y, z, s):
    p.box((x, y, z), (2.6 * s, 3.0 * s, .7 * s), STEEL * .8, wall=.09 * s)
    p.box((x + .3 * s, y + .65 * s, z), (2.3 * s, .55 * s, .35 * s), STEEL)
    p.box((x - .2 * s, y - .1 * s, z), (.5 * s, 1.0 * s, .3 * s), STEEL * .9)
    p.wire([(x - .9 * s, y + 1.2 * s, z), (x - .3 * s, y + .4 * s, z), (x + .8 * s, y + .2 * s, z)], .05 * s, STEEL * 1.4)
    p.disc((x, y - .75 * s, z), .3 * s, .7 * s, -STEEL * .9)
    p.cut(bar(x, y - 1.05 * s, .22 * s, .6 * s), z, .3 * s, -STEEL * .7)


def small_key(p, x, y, z, lean, s, mu=7.0, bits=(1, .6, .9)):
    r = rot(z=lean)
    at = np.array([x, y, z])
    p.wire([at + r @ np.array([0, t, 0]) * s for t in (0, 3.0)], .13 * s, mu)
    p.ring(at + r @ np.array([0, 3.75, 0]) * s, .68 * s, .15 * s, mu)
    p.disc(at + r @ np.array([0, 2.9, 0]) * s, .24 * s, .4 * s, mu * .6)
    for i, b in enumerate(bits):
        c = at + r @ np.array([.42, .12 + i * .3, 0]) * s
        p.box(c, (.7 * s * b, .2 * s, .12 * s), mu, r, edge=.02)


def box(**_):
    p = Plate(28)
    z = 5
    p.box((0, 0, z), (20, 14, 8), WOOD * 1.5, wall=.9, edge=.2)
    for i in range(16):  # The grain of the lid.
        y = -6.6 + i * .88
        p.wire([(x, y + .16 * math.sin(x * .5 + i * 1.7) + .08 * math.sin(x * 1.3 + i), z) for x in np.linspace(-9.8, 9.8, 40)], .045, .9)
    p.box((0, 2.9, z), (20.2, .12, 8.2), .7, wall=.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.cut([(sx * 10.1, sy * 7.1), (sx * 10.1, sy * 4.6), (sx * 9.2, sy * 4.6), (sx * 7.6, sy * 6.2), (sx * 7.6, sy * 7.1)], z + 4, .11, STEEL)
            for q in ((9.65, 5.1), (9.5, 6.6), (8.1, 6.65)):
                p.disc((sx * q[0], sy * q[1], z + 4), .16, .7, STEEL)
        p.box((sx * 5.4, 6.8, z - 4), (2.0, 1.6, .14), STEEL)
        p.rod((sx * 5.4 - 1, 7.3, z - 4), (sx * 5.4 + 1, 7.3, z - 4), .2, STEEL * .7)
    lock_works(p, 0, 3.2, z + 3.4, 1.05)
    # Another box, just the same, and in it the key to both.
    k = .42
    p.box((-.4, -2.7, z - 1), (20 * k, 14 * k, 8 * k), WOOD * 3.2, rot(z=-7), wall=.45, edge=.1)
    r = rot(z=-7)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.cut([tuple((r @ np.array([sx * a * k, sy * b * k, 0]))[:2] + [-.4, -2.7]) for a, b in ((10.1, 7.1), (10.1, 4.6), (9.2, 4.6), (7.6, 6.2), (7.6, 7.1))], z, .1, STEEL)
    lock_works(p, -.25, -1.35, z, .42)
    small_key(p, 1.4, -4.5, z - 1.5, 68, .82)
    p.marks("LOST PROPERTY 2", "R")
    return p.finish()


def bear(**_):
    p = Plate(30)
    z = 6
    plush = .17
    p.ball((0, -4.6, z), (6.0, 6.6, 5.2), plush, mottle=(.13, .45))
    p.ball((0, 5.6, z), (5.2, 4.7, 4.5), plush, mottle=(.13, .45))
    p.ball((0, 4.4, z + 3.6), (2.1, 1.7, 1.8), plush, mottle=(.12, .4))
    for sx in (-1, 1):
        p.ball((sx * 4.3, 9.6, z), (2.1, 2.1, 1.0), plush * 1.6, mottle=(.12, .4))
        p.ball((sx * 7.3, -1.8, z), (2.2, 4.7, 2.2), plush * 1.2, rot(z=sx * 38), mottle=(.13, .45))
        p.ball((sx * 4.8, -11.3, z + 1), (2.6, 4.3, 2.7), plush * 1.2, rot(z=sx * 20), mottle=(.13, .45))
        # Joints: a cardboard disc, a washer and a cotter pin.
        for x, y, r in ((sx * 5.0, .1, 1.3), (sx * 3.9, -8.4, 1.5)):
            p.disc((x, y, z), r, .5, .5, rot(y=62 * sx))
            p.disc((x, y, z), r * .45, .12, STEEL, rot(y=62 * sx), hole=.12)
            p.wire([(x - sx * .9, y + .25, z), (x + sx * .5, y, z), (x - sx * .9, y - .25, z)], .06, STEEL)
        p.disc((sx * 1.9, 6.7, z + 4), .52, .3, 1.6)
        p.ring((sx * 1.9, 6.7, z + 3.7), .16, .05, STEEL)
    p.disc((0, 1.3, z), 1.7, .5, .5, rot(x=70))
    p.disc((0, 1.3, z), .7, .12, STEEL, rot(x=70))
    for x, y in ((0, 5.0), (-.55, 4.3), (.55, 4.3)):
        p.ball((x, y - .1, z + 5), (.55, .32, .3), .8)
    # The growler
    p.disc((-1.9, -5.6, z), 1.6, 3.0, .55, rot(x=62, y=20), hole=1.45)
    p.disc((-1.9, -5.6, z), 1.5, .8, .5, rot(x=62, y=20))
    for q in range(4):
        p.ring((-1.9 + .1 * q, -5.0 - .45 * q, z), 1.35, .05, 2.2, rot(x=62, y=20))
    # Sewn in behind a row of little stitches: a locket on a chain.
    h = []
    for a in np.linspace(0, 2 * math.pi, 60, endpoint=False):
        h.append((2.2 + 1.5 * math.sin(a) ** 3, -3.2 + (1.3 * math.cos(a) - .5 * math.cos(2 * a) - .2 * math.cos(3 * a) - .1 * math.cos(4 * a))))
    p.cut(h, z + 1, .34, 5.0, .5)
    p.wire([(x, y, z + 1) for x, y in h], .09, 9, closed=True)
    p.words("E", 2.2, -3.1, 1.15, -1.3, "script", z=z + 1)
    p.ring((2.2, -1.75, z + 1), .2, .06, 9)
    chain = [(2.2, -1.6), (3.4, -.9), (3.9, -2.4), (4.1, -4.6), (2.9, -6.2), (1.3, -6.0), (.4, -4.8), (.7, -3.1), (1.0, -1.7), (2.1, -1.6)]
    n = 60
    ts = np.linspace(0, len(chain) - 1, n)
    for i, t in enumerate(ts):
        x, y = np.interp(t, range(len(chain)), [c[0] for c in chain]), np.interp(t, range(len(chain)), [c[1] for c in chain])
        p.ring((x, y, z + .6), .13, .035, 16, rot(x=0 if i % 2 else 70))
    for i in range(9):
        p.cut(bar(-.9 + i * .1, -.4 - i * .85, .7, .07, 14), z + 5, .1, 3)
    p.marks("LOST PROPERTY 3", "R")
    return p.finish()


def violin_outline(s=1.0, x0=0.0, y0=0.0):
    half = [(0, 17.8), (2.2, 17.7), (5.2, 17.0), (7.4, 15.0), (8.2, 12.3), (7.8, 9.7), (6.9, 7.9), (7.3, 7.1), (6.3, 6.3), (5.5, 4.2), (5.4, 1.8), (6.0, -.8), (7.9, -2.5), (7.8, -3.2), (9.0, -4.6), (10.1, -7.6), (10.2, -10.8), (8.9, -14.4), (6.0, -16.9), (2.6, -17.7), (0, -17.8)]
    every = half + [(-x, y) for x, y in half[-2:0:-1]]
    return [(x0 + x * s, y0 + y * s) for x, y in round_off(every, 2)]


def violin(**_):
    p = Plate(44, shift=(0, 2.9))
    z = 5
    # The case
    case = round_off([(-7, 26), (7, 26), (9.4, 20), (11.4, 4), (14.2, -12), (12.4, -19), (7, -20.6), (-7, -20.6), (-12.4, -19), (-14.2, -12), (-11.4, 4), (-9.4, 20)], 3)
    p.cut(case, z, 1, .22)
    p.wire([(x, y, z) for x, y in case], .32, .75, closed=True)
    for sx in (-1, 1):
        p.box((sx * 11.3, 6.5, z), (.8, 2.0, 1.2), STEEL, rot(z=sx * 6), wall=.12)
        p.box((sx * 13.6, -9, z), (.8, 2.0, 1.2), STEEL, rot(z=sx * -8), wall=.12)
    # The violin
    s = .82
    y0 = -4.5
    body = violin_outline(s, 0, y0)
    p.cut(body, z, .5, 1.3, mottle=(.03, 1))
    p.wire([(x, y, z) for x, y in body], .17, 3.2, closed=True)
    inner = [(x * .955, (y - y0) * .97 + y0) for x, y in body]
    p.wire([(x, y, z) for x, y in inner], .05, 5, closed=True)
    for sx in (-1, 1):  # Blocks and sound holes
        p.cut(bar(sx * 5.6 * s, y0 + 6.9 * s, 1.6, 1.4, sx * 40), z, 1, .5)
        p.cut(bar(sx * 6.0 * s, y0 - 2.4 * s, 1.8, 1.5, sx * -40), z, 1, .5)
        f = [(sx * (3.7 + .75 * math.sin(t * 3.1) + t * .55), y0 + 2.8 - 5.4 * (t + 1) / 2) for t in np.linspace(-1, 1, 24)]
        p.wire([(x, y, z) for x, y in f], .15, -1.6)
        p.disc((f[0][0] - sx * .35, f[0][1], z), .28, .5, -.8)
        p.disc((f[-1][0] + sx * .35, f[-1][1], z), .36, .5, -.8)
    p.cut(bar(0, y0 + 16.6 * s, 3.6, 1.7), z, 1, .8)
    p.cut(bar(0, y0 - 16.9 * s, 3.4, 1.2), z, 1, .8)
    p.box((-1.7, y0 + .2, z), (.42, 20, .7), 1.0, rot(z=1.5), edge=.1)  # The bar
    p.disc((1.9, y0 - 1.3, z), .3, 3, .9)  # The post
    p.box((0, y0 + 13.6, z + 1), (2.6, 21, .6), 1.0, rot(z=0), edge=.2)
    p.turned([(0, .9), (.6, 1.0), (1, 1.35)], (0, y0 + 24.5, z), (0, y0 + 14.4, z), .55)
    p.box((0, y0 + 26.4, z), (2.0, 4.8, 1.8), .7, wall=.45, edge=.2)
    p.disc((0, y0 + 29.3, z), .95, 2.1, .5, rot(y=90))
    p.spiral((0, y0 + 29.3, z), .15, .85, 2.4, .1, 3)
    p.cut([(-1.05, y0 - 5.6), (1.05, y0 - 5.6), (1.7, y0 - 14.0), (-1.7, y0 - 14.0)], z + 2, .5, 1.6, .25)
    p.box((0, y0 - 1.0, z + 2), (3.8, .35, 2.4), 1.0)
    for i in range(4):
        x = (i - 1.5)
        p.wire([(x * 1.1, y0 - 6.2, z + 2), (x * .95, y0 - 1.0, z + 3), (x * .5, y0 + 24, z + 1), (x * .3, y0 + 25.2 + (i % 2) * 1.7, z)], (.05, .035, .03, .022)[i], 26)
        side = 1 if i % 2 else -1
        yy = y0 + 25.2 + (i // 2) * 1.9 + (i % 2) * .8
        p.rod((side * -1.1, yy, z), (side * 1.9, yy, z), .26, 1.4, .34)
        p.ball((side * 2.5, yy, z), (.75, .55, .3), 1.4)
        p.cut(bar(x * .85, y0 - 6.8, .2, .8), z + 2.4, .2, STEEL)
    # The bow, in the lid
    p.wire([(9.9, -15, z + 3), (9.5, -4, z + 3), (8.9, 8, z + 3), (7.6, 22.6, z + 3)], .3, 1.1)
    p.wire([(10.6, -14.6, z + 3), (8.4, 22.4, z + 3)], .14, .5)
    p.box((10.4, -13.6, z + 3), (1.1, 2.6, .8), 1.9, rot(z=2))
    p.spring((9.9, -12, z + 3), (9.75, -8.5, z + 3), .34, 16, .03, 14)
    # A clockwork mouse, asleep where the music comes from.
    m = np.array([.9, y0 - 9.6, z - .5])
    p.ball(m, (1.9, 1.25, 1.1), .55, rot(z=-12))
    p.box(m + [.1, 0, 0], (2.1, 1.1, .8), 3.6, rot(z=-12), wall=.09, edge=.2)
    gear(p, m[0] + .45, m[1] - .05, m[2], .4, 14, 6)
    gear(p, m[0] - .25, m[1] + .12, m[2], .32, 12, 6, spokes=3)
    p.spiral(m + [.1, 0, .2], .08, .42, 5, .02, 20)
    for q in (-.7, .7):
        p.disc(m + [q, -.85, .2], .3, .12, 7, hole=.1)
    p.ring(m + [-1.45, .75, 0], .36, .05, 6)
    p.ring(m + [-1.0, .95, .3], .32, .05, 6)
    p.wire([m + np.array(q) for q in ((1.8, -.3, 0), (2.6, -.1, 0), (2.9, -.8, 0), (2.2, -1.5, 0), (.6, -1.6, 0), (-1.2, -1.45, 0))], .06, 4, smooth=True)
    winding_key(p, m + [.35, 1.3, .5], 10, .28)
    p.marks("LOST PROPERTY 4", "R")
    return p.finish()


def loaf(**_):
    p = Plate(30)
    z = 5
    r = rot(z=24)
    p.ball((0, 0, z), (11.6, 5.6, 5.0), .115, r, mottle=(.10, .8))
    p.ball((0, 0, z), (11.9, 5.9, 5.3), .09, r)
    for i in range(230):  # The holes in the crumb.
        a, q = dice.uniform(0, 2 * math.pi), math.sqrt(dice.uniform(0, 1)) * .9
        c = r @ np.array([11 * q * math.cos(a), 5.1 * q * math.sin(a), 0])
        s = float(dice.uniform(.12, .55))
        p.ball(c + [0, 0, z], (s * 1.3, s * .9, s * .9), -.13, r, steps=10)
    for i in range(5):
        c = np.array([-7.2 + i * 3.6, .3, 0])
        p.wire([tuple(r @ (c + np.array([.9 * t, 3.3 * t, 0])) + np.array([0, 0, z + 4])) for t in np.linspace(-1, 1, 9)], .32, -.3)
    # The file
    r2 = rot(z=17)
    at = np.array([-.4, .1, z])
    blade = [(-3.6, -.62), (7.6, -.5), (8.0, 0), (7.6, .5), (-3.6, .62)]
    p.cut([tuple((r2 @ np.array([x, y, 0]))[:2] + at[:2]) for x, y in blade], z, .34, 5)
    for i in range(70):
        x = -3.4 + i * .155
        p.wire([tuple(r2 @ np.array([x + .16 * s, .5 * s, 0]) + at) for s in (-1, 1)], .03, -14 if i % 2 else 16)
    p.cut([tuple((r2 @ np.array([x, y, 0]))[:2] + at[:2]) for x, y in ((-3.6, -.3), (-6.6, -.1), (-6.6, .1), (-3.6, .3))], z, .3, 5)
    p.turned([(0, .55), (.2, .8), (.6, .62), (.9, .75), (1, .5)], r2 @ np.array([-9.0, 0, 0]) + at, r2 @ np.array([-4.0, 0, 0]) + at, .5)
    p.disc(r2 @ np.array([-4.1, 0, 0]) + at, .62, .5, 4, r2 @ rot(y=90), hole=.5)
    p.words("LOVE, MOTHER", *(r2 @ np.array([2.2, 0, 0]) + at)[:2], .78, -1.35, "sign", 17, z)
    p.marks("LOST PROPERTY 5", "R")
    return p.finish()


def musicbox(**_):
    p = Plate(24, eye=(0, 3, 90))
    z = 4
    p.box((0, -1.6, z), (15, 10.4, 7.4), WOOD * 1.5, wall=.7, edge=.15)
    p.box((0, 3.65, z), (15.6, .5, 8), WOOD, edge=.1)
    for sx in (-1, 1):
        p.box((sx * 4.6, 3.6, z - 3.8), (1.4, 1.0, .12), BRASS)
        p.rod((sx * 6.2, -7.4, z), (sx * 6.2, -6.6, z), .5, 1.0)
        for y in (-6.2, 2.9):
            p.disc((sx * 6.9, y, z + 3.6), .13, .8, STEEL)
    # The movement
    p.box((0, -5.3, z), (12.2, .35, 5.6), BRASS * .5)
    p.turned([(0, 1.35), (1, 1.35)], (-3.1, -2.7, z), (3.7, -2.7, z), BRASS, wall=.1)
    p.rod((-4.6, -2.7, z), (5.2, -2.7, z), .13, STEEL)
    for i in range(190):
        a, x = dice.uniform(0, 2 * math.pi), round(dice.uniform(-2.9, 3.5) / .16) * .16
        y0, z0 = math.cos(a), math.sin(a)
        p.wire([(x, -2.7 + 1.34 * y0, z + 1.34 * z0), (x, -2.7 + 1.56 * y0, z + 1.56 * z0)], .035, 26)
    for i in range(40):  # The comb
        x = -2.9 + i * .165
        deep = 2.1 - i * .022
        p.cut(bar(x, -.95 + deep / 2 + .1, .115, deep), z + 1.6, .1, STEEL * 1.4)
    p.box((.35, 1.25, z + 1.6), (7.2, .55, .4), STEEL)
    for x in (-2.4, .3, 3.0):
        p.disc((x, 1.25, z + 1.9), .24, .5, STEEL)
    p.turned([(0, 1.65), (1, 1.65)], (-5.8, -2.7, z), (-3.5, -2.7, z), BRASS, wall=.09)  # The spring in its barrel
    for i in range(7):
        p.box((-4.65, -2.7, z), (2.0, 2.9 - i * .4, 2.9 - i * .4), 5.5, wall=.05)
    gear(p, 4.5, -2.7, z, 1.45, 34, 3.4, .16, 5)
    gear(p, 5.6, -1.0, z + .3, .7, 18, 3.4, .16, 3)
    p.spring((5.6, .1, z), (5.6, 2.3, z), .3, 6, .07, 9)
    p.cut(bar(5.6, 2.7, 1.5, .5), z, .05, 5)
    winding_key(p, (-6.9, -2.7, z), -90, .8)
    # The dancer, on her spring
    p.box((0, 4.1, z), (3.4, .35, 3.4), 1.0)
    p.spring((0, 4.2, z), (0, 6.0, z), .42, 7, .05, 14)
    p.wire([(0, 6, z), (0, 13.2, z)], .06, 14)
    p.turned([(0, .1), (.55, .14), (.7, .35), (.82, .52), (1, .3)], (0, 6.0, z), (0, 10.6, z), .9)
    p.turned([(0, 2.4), (.3, 2.1), (.7, 1.1), (1, .35)], (0, 8.0, z), (0, 9.0, z), .16)
    for q in range(28):
        a = q * math.pi / 14
        p.wire([(.4 * math.cos(a), 9.0, z + .4 * math.sin(a)), (2.4 * math.cos(a), 8.1 + .15 * (q % 2), z + 2.4 * math.sin(a))], .03, 1.6)
    p.ball((0, 11.5, z), (.52, .62, .52), 1.0)
    p.ball((0, 12.2, z), .3, 1.0)
    for sx in (-1, 1):
        p.wire([(sx * .4, 10.5, z), (sx * 1.35, 11.4, z), (sx * .9, 12.8, z), (sx * .1, 13.5, z)], .12, 1.3)
    p.marks("LOST PROPERTY 6", "R")
    return p.finish()


def bottle_ship(p, c, s, deeper=True):
    """A ship in a bottle, lying on its side, the neck to the right."""
    c = np.array(c, float)

    def at(x, y, z=0):
        return c + np.array([x, y, z]) * s
    glass = GLASS / math.sqrt(s) * (1 if deeper else 2.2)
    out = [(0, .5), (.015, 4.4), (.04, 5.1), (.10, 5.25), (.55, 5.25), (.66, 4.7), (.74, 3.0), (.80, 1.75), (.84, 1.5), (.955, 1.45), (.96, 1.85), (.995, 1.85), (1, 1.6)]
    p.turned([(t, r * s) for t, r in out], at(-12.5, 0), at(12.5, 0), glass, wall=.32 * s, steps=90)
    p.turned([(0, 3.8 * s), (.5, 2.4 * s), (1, .6 * s)], at(-12.4, 0), at(-10.6, 0), glass * .9, wall=.4 * s)
    p.rod(at(9.6, 0), at(13.2, 0), 1.2 * s, .16 / s, 1.3 * s)
    p.cut([tuple(at(x, y)[:2]) for x, y in [(-11.6, -4.6)] + [(x, -2.7 + .22 * math.sin(x * 2.1)) for x in np.linspace(-11.9, 5.2, 40)] + [(3.4, -4.7)]], c[2], 4 * s, .3 / s, mottle=(.1, .5 * s))
    # The ship
    hull = [(-7.2, -.4), (-7.0, -1.9), (-5.9, -3.2), (1.2, -3.3), (3.2, -2.2), (4.3, -.3), (2.6, -.75), (-3.0, -1.0), (-5.2, -.7)]
    p.cut([tuple(at(x, y)[:2]) for x, y in round_off(hull, 2)], c[2], 1.7 * s, .5 / s, .6 * s)
    for i in range(9):
        p.wire([at(-6.4 + i * 1.05, -.95), at(-6.2 + i * 1.0, -3.1)], .06 * s, 3 / s)
    for i in range(6):
        p.disc(at(-4.6 + i * 1.1, -1.75, 1), .17 * s, .3 * s, 7 / s)
    p.wire([at(3.9, -.5), at(6.7, 1.0)], .1 * s, 1.6 / s)
    for x, h in ((-5.0, 3.2), (-1.7, 4.2), (1.4, 3.5)):
        p.wire([at(x, -1.2), at(x + .1, h)], .1 * s, 2.4 / s)
        for k, (yy, half) in enumerate(((.6, 1.45), (1.9, 1.2), (3.0, .85))):
            if yy > h - .3:
                continue
            p.wire([at(x - half, yy), at(x + half, yy)], .06 * s, 2.4 / s)
            top = yy
            p.cut([tuple(at(*q)[:2]) for q in ((x - half, top), (x + half, top), (x + half * 1.15, top - 1.1), (x, top - .85), (x - half * 1.15, top - 1.1))], c[2], .1 * s, 1.3 / s)
        for dx in (-1.5, -.9, .9, 1.5):
            p.wire([at(x + dx, -.95), at(x + .1, h * .9)], .022 * s, 8 / s)
    for a, b_ in (((6.7, 1.0), (1.5, 3.5)), ((1.5, 3.5), (-1.6, 4.2)), ((-1.6, 4.2), (-4.9, 3.2)), ((-4.9, 3.2), (-7.1, -.4)), ((6.7, 1), (1.45, 1.8))):
        p.wire([at(*a), at(*b_)], .022 * s, 9 / s)


def ship(turn=None, **size):
    p = Plate(30, turn=turn, about=(0, 0, 6), **size)
    bottle_ship(p, (0, 0, 6), 1.0)
    bottle_ship(p, (-1.4, -2.15, 6), .145, False)  # In the hold.
    p.ball((8.3, -.1, 6), (.9, .75, .8), .25)
    if not size:
        for x in (-7, 5):
            p.cut([(x - 1.2, -8.2), (x + 1.2, -8.2), (x + .8, -5.6), (x + .45, -5.0), (x - .45, -5.0), (x - .8, -5.6)], 6, 6, WOOD * .8, .4)
        p.box((-1, -8.4, 6), (17, .9, 7), WOOD, edge=.2)
        p.marks("LOST PROPERTY 7", "R")
    return p.finish()


def shoe_parts(p, x, y, z, s, flip=1, turn=0):
    """A walking shoe from above: nails round the heel and sole, and eyelets."""
    r = rot(z=turn)

    def at(a, b_):
        return tuple((r @ np.array([a * s * flip, b_ * s, 0]))[:2] + [x, y])
    sole = round_off([(-1.2, -7), (1.3, -7), (1.7, -4.5), (1.4, -1), (2.4, 3), (2.0, 6), (.6, 7.5), (-1.2, 6.8), (-2.2, 4), (-1.7, 0), (-1.6, -4.5)], 2)
    p.cut([at(*q) for q in sole], z, 1.0, .38)
    p.wire([(*at(*q), z) for q in sole], .1, .9, closed=True)
    p.cut([at(*q) for q in round_off([(-1.2, -7), (1.3, -7), (1.6, -5), (1.4, -3), (-1.5, -3), (-1.6, -5)], 2)], z, 1.4, .4)
    p.cut([at(*q) for q in ((-.35, -3), (.35, -3), (.4, 1.4), (-.3, 1.4))], z, .1, STEEL)
    for i in range(0, len(sole), 2):
        q = sole[i]
        p.disc((*at(q[0] * .84, q[1] * .94), z), .09, 1.0, STEEL)
    for i in range(5):
        for k in (-.55, .55):
            p.ring((*at(k + .1, 1.2 + i * .75), z + 2), .15 * s, .045, STEEL * 1.4)


def suitcase(**_):
    p = Plate(52, eye=(0, 0, 160))
    z = 7
    p.box((0, -4, z), (44, 31, 14), .16, wall=.5, edge=1.4)
    p.box((0, -4, z), (44.4, 31.4, .8), .9, wall=.3, edge=1.4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.ring((sx * 20.6, -4 + sy * 14.1, z), 1.5, .16, STEEL * .8)
        p.box((sx * 13, 11.6, z), (3.0, 2.2, 1.0), STEEL * .8, wall=.1)
        p.box((sx * 13, 12.0, z + .5), (1.4, 1.3, .3), STEEL)
        p.box((sx * 14, -19.6, z), (4, .8, .5), STEEL * .8)
        p.disc((sx * 5, 12.2, z), .6, .7, STEEL)
    p.wire([(-5, 12.2, z), (-4.4, 14.6, z), (0, 15.4, z), (4.4, 14.6, z), (5, 12.2, z)], .5, .8, smooth=True)
    # Pajamas, folded: only the buttons tell
    p.box((-9.5, -9.5, z), (19, 14, 3.0), CLOTH, edge=1.3)
    p.box((-9.5, -9.5, z), (17.5, 12.6, 2.6), CLOTH, edge=1.2)
    for i in range(5):
        p.disc((-9.3, -4.6 - i * 2.4, z + 2), .5, .2, 2.4)
        for dx in (-.12, .12):
            p.disc((-9.3 + dx, -4.6 - i * 2.4, z + 2), .06, .2, -2.4)
    shoe_parts(p, 6.5, -10.4, z - 2, 1.0, 1, 12)
    shoe_parts(p, 12.4, -10.8, z - 1, 1.0, -1, 190)
    # Toothbrush, spectacles, snow globe, harmonica
    p.cut(bar(-10, 4.0, 13, .7, 8), z, .4, .8)
    for i in range(9):
        for k in (-.16, .16):
            c, s_ = math.cos(math.radians(8)), math.sin(math.radians(8))
            u, v = 3.0 + i * .36, k
            p.disc((-10 + u * c - v * s_, 4.0 + u * s_ + v * c, z + .5), .06, .5, STEEL * 1.4)
    p.disc((14.6, 4.6, z), 3.4, 2.8, .8, rot(x=90), hole=2.9)
    p.ball((14.6, 6.6, z), 3.3, .28)
    p.ball((14.6, 6.6, z), 3.05, -.03)
    tower_shape(p, 14.6, 4.2, z, .52, 1.4)
    for i in range(26):
        a, q = dice.uniform(0, 2 * math.pi), math.sqrt(dice.uniform(0, 1)) * 2.8
        p.ball((14.6 + q * math.cos(a), 6.6 + q * math.sin(a), z), .12, 3, steps=8)
    glasses_shape(p, -.4, 7.4, z, .9)
    p.box((2.6, 1.4, z), (9.8, 2.6, 2.4), 2.0, rot(z=-6), wall=.1, edge=.3)
    for i in range(10):
        r = rot(z=-6)
        q = r @ np.array([-4.0 + i * .9, 0, 0]) + np.array([2.6, 1.4, z])
        p.cut(bar(q[0], q[1], .34, 1.7, -6), z, .5, -1.5)
    # A clock that has been told to be quiet
    movement(p, -15.4, 6.6, z, .8)
    p.ring((-15.4, 6.6, z), 3.2, .22, STEEL)
    p.marks("LOST PROPERTY 8", "R")
    return p.finish()


def valve(p, x, y, z, s=1.0):
    """A radio valve: a glass envelope, a plate, grids, and pins."""
    p.turned([(0, 1.15 * s), (.2, 1.25 * s), (.62, 1.25 * s), (.8, .85 * s), (.95, .55 * s), (1, .1)], (x, y, z), (x, y + 6.4 * s, z), GLASS, wall=.11)
    p.turned([(0, 1.25 * s), (.9, 1.25 * s), (1, 1.1 * s)], (x, y - 1.3 * s, z), (x, y + .2 * s, z), .5)
    p.box((x, y + 3.0 * s, z), (1.35 * s, 2.5 * s, .8 * s), STEEL * .8, wall=.05, edge=.1)
    p.spring((x, y + 1.7 * s, z), (x, y + 4.3 * s, z), .3 * s, 16, .022, 26)
    for q in (-.8, -.3, .3, .8):
        p.wire([(x + q * s, y - 2.0 * s, z), (x + q * .7 * s, y + 1.6 * s, z)], .06, STEEL)
    p.disc((x, y + 1.5 * s, z), .8 * s, .1, .9, rot(x=90))
    p.disc((x, y + 4.5 * s, z), .8 * s, .1, .9, rot(x=90))
    p.ring((x, y + 5.6 * s, z), .4 * s, .1 * s, 3.5, rot(x=80))


def radio(**_):
    p = Plate(36, eye=(0, 0, 130))
    z = 8
    shape = [(-11.5, -17), (11.5, -17), (11.5, 4)] + [(11.5 * math.cos(a), 4 + 12.5 * math.sin(a)) for a in np.linspace(0, math.pi, 30)] + [(-11.5, 4)]
    inner = [(x * .92, (y + .3) * .945) for x, y in shape]
    p.cut(shape, z, 1.1, .38)
    p.cut(shape, z, 13, .11, holes=[inner])
    p.wire([(x, y, z + 6) for x, y in shape], .3, .5, closed=True)
    p.box((0, -17.2, z), (24.6, 1.2, 15), WOOD, edge=.2)
    # Fretwork over the loudspeaker
    c = (0, 7.0, z + 4)
    p.disc(c, 7.2, .5, .9, hole=6.4)
    p.turned([(0, 1.3), (.15, 1.5), (1, 6.4)], (0, 7, z + 1), (0, 7, z + 4.5), .8, wall=.09)
    for r in (2.6, 3.8, 5.0, 6.1):
        p.ring((0, 7, z + 2 + r * .35), r, .06, .9)
    p.disc((0, 7, z), 2.4, 2.4, 1.6)
    p.ring((0, 7, z), 2.5, .5, 1.6)
    for a in range(45, 360, 90):
        p.wire([(2.4 * math.cos(math.radians(a)), 7 + 2.4 * math.sin(math.radians(a)), z), (6.7 * math.cos(math.radians(a)), 7 + 6.7 * math.sin(math.radians(a)), z + 4)], .22, 3)
    # The chassis
    p.box((0, -8.4, z), (20.4, .25, 11), .55)
    p.box((0, -10.4, z), (20.4, 4.0, 11), .9, wall=.1)
    for x, s in ((-8.2, .92), (-5.0, .92), (4.4, .92), (7.9, 1.1)):
        valve(p, x, -7.0, z - 2, s)
    p.box((-.4, -6.6, z - 1), (3.6, 3.4, 3.6), 1.6, edge=.2)  # The transformer
    p.ring((-.4, -6.6, z + 1), 1.2, .3, 1.8)
    for i in range(11):  # The tuning condenser
        p.cut(oval(-.2 + i * .02, -13.2, 2.4, 2.4, 0, 180) if i % 2 else oval(0, -13.2, 2.1, 2.1, 140, 320), z - 2 + i * .3, .05, 5)
    p.box((0, -12.2, z + 5.5), (8.4, 3.2, .2), .6)
    p.wire([(-3.9 + i * .39, -12.0 + (.35 if i % 5 == 0 else 0), z + 5.6) for i in range(21)], .05, 6)
    p.wire([(1.4, -13.4, z + 6), (1.4, -10.8, z + 6)], .07, 9)
    for x in (-7.4, 7.4):
        p.disc((x, -13.6, z + 7), 1.5, 1.3, 1.1)
        p.disc((x, -13.6, z + 4), .35, 6, 1.0)
        p.disc((x, -13.6, z + 3), 1.3, 1.1, 2.2, hole=1.1)
    p.spring((-9.2, -10.6, z), (-4.4, -10.6, z), .7, 26, .045, 12)
    p.spring((3.2, -10.2, z + 2), (6.4, -10.2, z + 2), .55, 20, .04, 12)
    for i in range(9):  # Resistors, wax condensers and the wires between them
        x, y = -8.6 + i * 2.1, -11.4 + (i * 37 % 5) * .42
        p.rod((x - .5, y, z + 2), (x + .5, y + .2, z + 2), .24, 2.2)
        p.wire([(x - 1.3, y - .1, z + 2), (x - .5, y, z + 2)], .05, 12)
        p.wire([(x + .5, y + .2, z + 2), (x + 1.2, y + .9, z + 2)], .05, 12)
    p.wire([(7.8, -8, z), (9.6, -2, z), (6.6, 2, z), (2.2, 6, z)], .07, 8)
    # And one small empty chair
    w = 6
    x, y = -3.2, -3.4
    for q in ((0, 0, 0, 2.6), (1.1, 0, 1.1, 1.2), (.25, 0, .25, 2.4), (1.35, 0, 1.35, 1.2)):
        p.wire([(x + q[0], y + q[1], z + 3), (x + q[2], y + q[3], z + 3)], .07, w)
    p.wire([(x - .05, y + 1.2, z + 3), (x + 1.4, y + 1.2, z + 3)], .1, w)
    for q in (1.7, 2.1, 2.5):
        p.wire([(x, y + q, z + 3), (x + .3, y + q - .05, z + 3)], .06, w)
    p.marks("LOST PROPERTY 9", "R")
    return p.finish()


def pine(p, c, s, k=1.0, lean=0.0):
    c = np.array(c, float)
    r = rot(z=lean)
    p.ball(c, np.array([6.0, 7.8, 5.8]) * s, .135 * k / s ** .7, r, mottle=(.05, .5))
    p.ball(c, np.array([1.3, 7.2, 1.3]) * s, .16 * k / s, r, mottle=(.1, .3))
    for way in (-1, 1):  # The eyes, in two spirals
        for i in range(11):
            path = []
            for t in np.linspace(-1.3, 1.3, 40):
                a = way * t * 1.5 + i * 2 * math.pi / 11
                path.append(c + r @ (np.array([6.0 * math.cos(t) * math.sin(a), 7.8 * math.sin(t), 5.8 * math.cos(t) * math.cos(a)]) * s))
            p.wire(path, .13 * s, .75 * k / s)
    for i in range(80):
        t = -1.2 + 2.4 * (i + .5) / 80
        a = i * 2.39996
        q = np.array([5.7 * math.cos(t) * math.sin(a), 7.5 * math.sin(t), 5.5 * math.cos(t) * math.cos(a)]) * s
        p.ball(c + r @ q, .5 * s, .3 * k / s, steps=12)
    for i in range(30):  # The crown
        a = (i % 2 * 2 - 1) * (4 + i * 2.1) + dice.uniform(-4, 4)
        long = 8.4 - i * .16
        base = np.array([dice.uniform(-.9, .9), 7.2 - i * .01, dice.uniform(-1, 1)])
        path = [c + r @ ((base + np.array([math.sin(math.radians(a * (1 + .5 * t))) * long * t, math.cos(math.radians(a * (1 + .5 * t))) * long * t, 0])) * s) for t in np.linspace(0, 1, 9)]
        for j, (u, v) in enumerate(zip(path, path[1:])):
            p.wire([u, v], (.62 * (1 - j / 8.5)) * s, .10 * k / s)


def pineapple(**_):
    p = Plate(25, shift=(0, 3.6))
    pine(p, (0, 0, 6), 1.0)
    pine(p, (.5, -1.4, 6), .3, 1.3, 12)
    p.marks("LOST PROPERTY 10", "R")
    return p.finish()


def house_shape(p, x, y, z, s, k=1.0, full=True):
    def at(a, b_, c=0):
        return (x + a * s, y + b_ * s, z + c * s)

    def wood(a, b_, w, h, d=.4, turn=0, mu=.9):
        p.cut([at(*q)[:2] for q in bar(a, b_, w, h, turn)], z, d * s, mu * k / s)
    p.cut([at(*q)[:2] for q in ((-9, -10), (9, -10), (9, 3), (0, 11.5), (-9, 3))], z, .5 * s, .55 * k / s)
    for q in (-9, 9, 0):
        wood(q, -3.5, .45, 13, 6, mu=.12)
    for q in (-10, -3.6, 3):
        wood(0, q, 18.4, .45, 6, mu=.12)
    for sx in (-1, 1):
        wood(sx * 4.9, 7.1, 13.2, .5, 6, -sx * 43.5, .12)
    wood(5.4, 9.2, 1.8, 4.6, 2, mu=.3)
    for r_, (a, b_) in enumerate(((-4.5, -6.6), (4.5, -6.6), (-4.5, 0), (4.5, 0))):  # Windows, with panes scored in glass
        dx = -2.7 if a < 0 else 2.7
        p.box(at(a + dx, b_ + .4, 3), (2.1 * s, 2.7 * s, .3 * s), 1.6 * k / s, wall=.2 * s)
        wood(a + dx, b_ + .4, 2.0, .13, .3, mu=1.8)
        wood(a + dx, b_ + .4, .13, 2.6, .3, mu=1.8)
    if not full:
        return
    for i in range(7):  # Stairs
        wood(.8 + i * .55, -9.4 + i * .82, .9, .22, 2, mu=.4)
    for q in [(-8.6 + i * 2.15, h) for i in range(9) for h in (-10, -3.6, 3)] + [(sx * (1 + i * 1.7), 10.9 - i * 1.62) for sx in (-1, 1) for i in range(5)]:
        p.wire([at(q[0], q[1] - .5), at(q[0], q[1] + .5)], .07 * s, 11)
    m = 4.5
    # Beds, a table, chairs, a stove and a piano in tin
    p.box(at(-4.6, -2.7), (4.2 * s, .4 * s, 2 * s), m * .5)
    for q in (-6.7, -2.5):
        p.wire([at(q, -3.4), at(q, -1.2 if q < -5 else -2.0)], .12 * s, m)
    for q in range(6):
        p.wire([at(-6.7, -1.3), at(-6.7, -2.6)], .05, m)
    p.box(at(3.4, -7.6), (2.6 * s, .2 * s, 2 * s), m * .5)
    p.wire([at(3.4, -9.7), at(3.4, -7.6)], .14 * s, m)
    for q in (1.7, 5.2):
        p.wire([at(q, -9.7), at(q, -8.5), at(q + (1 if q < 3 else -1) * .8, -8.5), at(q + (1 if q < 3 else -1) * .8, -9.7)], .07 * s, m)
        p.wire([at(q, -8.5), at(q, -7.0)], .07 * s, m)
    p.box(at(-6.5, -8.6), (2.2 * s, 2.2 * s, 1.6 * s), m * .7, wall=.14 * s)
    p.wire([at(-6.5, -7.5), at(-6.5, -4)], .2 * s, m)
    p.box(at(4.0, -2.1), (3.0 * s, 1.9 * s, 1 * s), m * .32)
    for i in range(14):
        p.wire([at(2.7 + i * .2, -2.2), at(2.7 + i * .2, -2.7)], .04, 9)
    p.ring(at(-2.2, -6.2), .5 * s, .08 * s, m)  # The hall clock
    p.wire([at(-2.2, -6.7), at(-2.2, -9.2)], .1 * s, m)
    p.spring(at(-8.0, 2.2), at(-4.4, 1.7), .13 * s, 12, .025, 16)  # A bell on a wire
    p.turned([(0, .5 * s), (.5, .35 * s), (1, .06 * s)], at(-4.2, 1.2), at(-4.2, 2.0), m, wall=.07 * s)


def dollhouse(**_):
    p = Plate(27)
    house_shape(p, 0, -.6, 5, 1.0, 1.7)
    house_shape(p, -.4, 4.9, 5, .22, 2.4, False)  # In the attic, somebody else's.
    p.marks("LOST PROPERTY 11", "R")
    return p.finish()


def tower_shape(p, x, y, z, s, k=1.0):
    """The outside of the tower: three setbacks and a mast."""
    for w, y0, y1 in ((4.4, 0, 1.6), (3.4, 1.6, 5.6), (2.6, 5.6, 8.0), (1.6, 8.0, 9.0)):
        p.cut(bar(x, y + (y0 + y1) / 2 * s, w * s, (y1 - y0) * s), z, 1, k)
    p.wire([(x, y + 9 * s, z), (x, y + 10.6 * s, z)], .09 * s, 6 * k)


def tower(**_):
    """The brass model, and more floors than it has. The window is lit by the shader."""
    p = Plate(20)
    z = 3
    blocks = ((5.4, -9.0, -7.2), (4.2, -7.2, -1.2), (3.2, -1.2, 3.0), (2.0, 3.0, 4.6))
    p.box((0, -9.5, z), (8.4, 1.0, 8.4), 1.3 * .4, edge=.15)
    p.box((0, -10.2, z), (9.4, .6, 9.4), .25, edge=.15)
    for w, y0, y1 in blocks:
        p.box((0, (y0 + y1) / 2, z), (w, y1 - y0, w), BRASS * .55, wall=.12, edge=.05)
        for i in range(int((y1 - y0) / .17)):
            p.cut(bar(0, y0 + .1 + i * .17, w - .25, .045), z, w * .8, .5)
        n = int(w / .42)
        for i in range(n + 1):
            p.cut(bar(-w / 2 + .1 + i * (w - .2) / n, (y0 + y1) / 2, .05, y1 - y0), z, w * .5, .55)
    p.cut(bar(0, -2.2, .9, 13.6), z, 1, .8)  # The shaft
    p.cut(bar(0, -2.2, .7, 13.6), z, 1, -.45)
    p.box((0, -4.6, z), (.6, .62, .6), 2.2)
    p.wire([(0, 4.6, z), (0, -4.3, z)], .035, 10)
    p.wire([(0, 4.6, z), (0, 6.6, z)], .08, BRASS)
    # The floors above, which are not there.
    for i in range(38):
        y = 4.75 + i * .17
        w = 2.0 - i * .008
        fade = .95 * (1 - i / 38) ** 1.3
        p.cut(bar(0, y, w, .05), z, 1, fade)
        for q in range(6):
            p.cut(bar(-w / 2 + q * w / 5, y, .05, .17), z, 1, fade * .7)
    p.marks("LOST PROPERTY 12", "R")
    return p.finish()


# The ten boxes ------------------------------------------------------------------------

def watch(**_):
    p = Plate(9)
    z = 1
    p.ring((0, -.4, z), 2.6, .17, BRASS)
    p.disc((0, -.4, z - .4), 2.6, .05, 3)
    p.disc((0, -.4, z), 2.4, .06, 2.4)
    movement(p, 0, -.4, z, .72, 8)
    for i in range(12):
        a = i * math.pi / 6
        p.cut(bar(2.12 * math.sin(a), -.4 + 2.12 * math.cos(a), .07, .3, -i * 30), z, .1, 9)
    for a, long, w in ((125, 1.2, .09), (-20, 1.8, .06)):
        r = math.radians(a)
        p.cut([(w * math.cos(r), -.4 - w * math.sin(r)), (long * math.sin(r), -.4 + long * math.cos(r)), (-w * math.cos(r), -.4 + w * math.sin(r))], z, .1, 14)
    p.rod((0, 2.3, z), (0, 2.9, z), .22, BRASS)
    p.disc((0, 3.0, z), .34, .3, BRASS, rot(x=90))
    p.ring((0, 3.5, z), .5, .08, BRASS * 1.2)
    path = [(0, 4.0), (1.0, 4.6), (2.4, 4.4), (3.4, 3.4), (3.7, 1.8), (3.5, 0), (3.6, -2), (3.0, -3.6), (1.6, -4.1)]
    for i, t in enumerate(np.linspace(0, len(path) - 1, 44)):
        p.ring((np.interp(t, range(9), [q[0] for q in path]), np.interp(t, range(9), [q[1] for q in path]), z), .15, .035, 14, rot(x=0 if i % 2 else 68, z=i * 9))
    return boxed(p, "I")


def boxed(p, number):
    """Every one of the ten was taken without opening its card box."""
    w, h = p.w * p.cm, p.h * p.cm
    p.box((0, 0, 1), (w * .86, h * .8, 1.6), .22, wall=w * .012, edge=w * .01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.cut(bar(sx * w * .40, sy * h * .37, w * .035, w * .008), 1, .1, 7)
    p.marks("BOX NOT OPENED  " + number, "R")
    return p.finish()


def bulb(**_):
    p = Plate(13)
    z = 3
    p.turned([(0, 1.25), (.12, 1.3), (.25, 1.75), (.42, 2.7), (.62, 3.15), (.8, 2.8), (.93, 1.7), (1, .15)], (0, -2.6, z), (0, 5.2, z), 1.2, wall=.1, steps=90)
    p.turned([(0, .6), (.3, 1.25), (1, 1.28)], (0, -5.0, z), (0, -2.5, z), 3.6, wall=.06)
    p.spring((0, -4.7, z), (0, -2.8, z), 1.3, 5, .09, 5)
    p.ball((0, -5.0, z), (.55, .3, .55), 8)
    p.turned([(0, .75), (.4, .4), (1, .22)], (0, -2.6, z), (0, .4, z), 1.3)
    for sx in (-1, 1):
        p.wire([(sx * .15, -4.8, z), (sx * .2, -1, z), (sx * .3, .5, z), (sx * 1.5, 2.3, z)], .045, 20)
        p.wire([(sx * .06, .4, z), (sx * .6, 2.0, z)], .03, 20)
    p.spring((-1.5, 2.3, z), (1.5, 2.3, z), .12, 44, .02, 60)
    return boxed(p, "II")


def keys(**_):
    p = Plate(13)
    p.ring((0, 3.2, 1), 1.5, .12, 7)
    for i, (lean, s, bits) in enumerate(((205, 1.05, (1, .5, .9)), (178, 1.2, (.9, 1, .4, .8)), (150, .9, (1, .6)), (232, .75, (.7, 1)))):
        r = rot(z=lean)
        ring_at = np.array([1.5 * math.sin(math.radians(lean)) * -1, 3.2 + 1.5 * math.cos(math.radians(lean)), 1 + i * .3])
        start = ring_at - r @ np.array([0, 3.75, 0]) * s * -1
        c = ring_at + r @ np.array([0, 3.75, 0]) * s
        small_key(p, *(ring_at + (c - ring_at)), 180 + lean, s, 7, bits)
    p.cut(oval(1.9, 5.0, .9, 1.4, turn=-40), 1, .1, 4, holes=[oval(1.25, 4.3, .2, .2)])
    p.words("39", 2.0, 5.1, 1.0, -.35, "bold", 50, 1)
    return boxed(p, "III")


def glasses_shape(p, x, y, z, s, mu=5.0):
    for sx in (-1, 1):
        p.ring((x + sx * 2.9 * s, y, z), 2.05 * s, .11 * s, mu)
        p.ball((x + sx * 2.9 * s, y, z), (2.0 * s, 2.0 * s, .3 * s), .9)
        p.wire([(x + sx * 4.95 * s, y + .4 * s, z), (x + sx * 5.5 * s, y + .3 * s, z), (x - sx * 1.0 * s, y - 2.9 * s - .5 * sx * s, z - 1), (x - sx * 3.6 * s, y - 3.0 * s - .5 * sx * s, z - 1), (x - sx * 4.6 * s, y - 4.2 * s - .5 * sx * s, z - 1)], .09 * s, mu, smooth=True)
        p.wire([(x + sx * .9 * s, y + .3 * s, z), (x + sx * .8 * s, y - .6 * s, z)], .12 * s, mu * .7)
        p.disc((x + sx * 5.2 * s, y + .35 * s, z), .15 * s, .4 * s, mu * 1.5)
    p.wire([(x - .95 * s, y + .3 * s, z), (x - .4 * s, y + .75 * s, z), (x + .4 * s, y + .75 * s, z), (x + .95 * s, y + .3 * s, z)], .12 * s, mu, smooth=True)


def glasses(**_):
    p = Plate(15)
    glasses_shape(p, 0, 1.6, 1, 1.0)
    return boxed(p, "IV")


def scissors(**_):
    p = Plate(15)
    z = 1
    for sx in (-1, 1):
        r = rot(z=sx * 13)

        def at(q):
            return tuple((r @ np.array([q[0] * sx, q[1], 0]))[:2] + np.array([0, .3]))
        p.cut([at(q) for q in ((-.55, -.9), (.45, -.7), (.5, .6), (.12, 5.8), (-.1, 6.0), (-.45, .8))], z + sx * .1, .2, 6)
        p.cut([at(q) for q in ((-.45, -.8), (.45, -.8), (.95, -3.0), (.3, -3.2))], z, .35, 6)
        c = at((1.15, -4.5))
        p.ring((*c, z), 1.35 if sx < 0 else 1.2, .22, 5)
    p.disc((0, .3, z), .32, .5, 7)
    p.cut(bar(0, .3, .5, .09, 30), z, .3, -6)
    return boxed(p, "V")


def harmonica(**_):
    p = Plate(15)
    z = 1.5
    r = rot(z=-9)
    p.box((0, 0, z), (10.6, 2.9, .9), 1.0, r, wall=.12, edge=.1)
    p.box((0, 0, z), (10.8, 3.6, 2.4), 1.7, r, wall=.07, edge=.4)
    for i in range(10):
        q = r @ np.array([-4.5 + i, 0, 0]) + np.array([0, 0, z])
        p.cut(bar(q[0], q[1], .62, 2.3, -9), z, .9, -.55)
        long = 1.9 - i * .1
        for dz, dy in ((.4, .1), (-.4, -.15)):
            t = r @ np.array([-4.5 + i, dy, 0])
            p.cut(bar(t[0] + dy * .4, t[1], .22, long, -9), z + dz, .1, 11)
            e = r @ np.array([-4.5 + i, dy + long / 2 * (1 if dz > 0 else -1), 0])
            p.disc((e[0], e[1], z + dz), .12, .2, 11)
    for sx in (-1, 1):
        q = r @ np.array([sx * 5.0, 0, 0])
        screw(p, q[0], q[1], z, .22)
    return boxed(p, "VI")


def nautilus(p, k=1.0, s=1.0, z=3):
    """Chambers on a spiral that grows threefold each turn."""
    grow = math.log(3.0) / (2 * math.pi)

    def at(a, share):
        out, inn = math.exp(grow * a), math.exp(grow * (a - 2 * math.pi)) if a > .5 else 0.05
        r = (inn + (out - inn) * share) * .0135 * s
        return np.array([r * math.cos(-a) * 1.0, r * math.sin(-a), z])
    end = 6.05 * math.pi
    top = 26.0 / (math.exp(grow * end) * .0135)
    base = at

    def pt(a, share):
        q = base(a, share)
        return np.array([q[0] * top * .3, q[1] * top * .3, z])
    outer = [pt(a, 1) for a in np.linspace(.4, end, 260)]
    # The shell's side walls, a little thicker toward the edge.
    p.cut([tuple(q[:2]) for q in outer[-88:]], z, 1, .3 * k, .8)
    p.wire(outer, .055 * s, 3.4 * k)
    p.wire(outer, .16 * s, .7 * k)
    a = .8
    n = 0
    while a < end - 1.7:
        wall = [pt(a + .34 * math.sin(t * math.pi) * (1 - .1 * t), t) for t in np.linspace(0, 1, 16)]
        p.wire(wall, (.028 + .01 * a / 6) * s, 3.4 * k)
        q = (wall[7] + wall[8]) / 2
        p.disc((q[0], q[1], z), .05 * a / 6 * s, .5, 2.4 * k)
        a += .225 + .004 * n
        n += 1


def shell(turn=None, **size):
    p = Plate(20, turn=turn, about=(0, 0, 3), **size)
    nautilus(p)
    if size:
        return p.finish()
    return boxed(p, "VII")


def corkscrew(**_):
    p = Plate(12)
    z = 1.5
    p.turned([(0, .55), (.15, .75), (.4, .62), (.5, .8), (.6, .62), (.85, .75), (1, .55)], (-3.4, 3.4, z), (3.4, 3.4, z), .5)
    p.rod((0, 3.5, z), (0, -.4, z), .22, 6)
    p.disc((0, 2.75, z), .4, .3, 6, rot(x=90))
    p.spring((0, -.4, z), (0, -4.9, z), lambda t: .42 * (1 - max(0, t - .8) * 4.5), 5.2, .13, 7)
    p.rod((0, 3.5, z), (0, 4.3, z), .14, 5)
    for i in range(16):
        a = -50 + i * 6.5
        p.wire([(-3.3 + .02 * i, 3.4, z), (-3.3 - 1.7 * math.cos(math.radians(a)), 3.4 + 1.7 * math.sin(math.radians(a)), z)], .03, .7)
    return boxed(p, "VIII")


def top(**_):
    p = Plate(12)
    z = 3
    p.turned([(0, .12), (.06, .3), (.25, 1.3), (.45, 2.6), (.6, 3.2), (.72, 2.9), (.86, 1.4), (1, .5)], (.4, -4.4, z), (-.3, 2.6, z), 1.4, wall=.09, steps=90)
    axis = np.array([-.7, 7.0, 0]) / math.hypot(.7, 7)
    p.wire([(.45, -4.7, z), np.array([-.3, 2.6, z]) + axis * 2.6], .1, 7)
    p.ball(np.array([-.3, 2.6, z]) + axis * 2.7, (.5, .38, .5), 1.6)
    p.spring((.1, -1.6, z), (-.35, 3.6, z), .28, 9, .05, 9)
    for q, r in ((.44, 2.2), (.62, 2.9)):
        c = np.array([.4 - .7 * q, -4.4 + 7 * q, z])
        p.disc(c, r, .1, 1.6, rot(x=86, z=6), hole=r * .35)
    for i in range(9):  # What makes it hum
        a = i * 2 * math.pi / 9
        p.cut(bar(0 + 2.2 * math.cos(a), -.2 + .3 * math.sin(a), .1, .5), z + 2 * math.sin(a), .1, 8)
    return boxed(p, "IX")


def padlock(**_):
    p = Plate(12)
    z = 1.5
    body = round_off([(-2.5, 1.0), (2.5, 1.0), (2.8, -1.4), (1.8, -4.2), (0, -4.9), (-1.8, -4.2), (-2.8, -1.4)], 3)
    p.cut(body, z, .25, 4.2)
    p.wire([(x, y, z) for x, y in body], .16, 5, closed=True)
    path = [(-1.7, -.2)] + [(-1.7 * math.cos(a), 2.3 + 2.0 * math.sin(a)) for a in np.linspace(0, math.pi, 20)] + [(1.7, .1)]
    p.wire([(x, y, z) for x, y in path], .32, 7)
    for i in range(4):
        x = -1.35 + i * .6
        p.cut(bar(x, -1.7 + (i * 29 % 3) * .16, .42, 1.6), z, .16, 6)
        p.spring((x, -.8, z), (x, .1, z), .13, 5, .03, 14)
    p.disc((.9, -2.9, z), .5, .5, -.7)
    p.cut(bar(.9, -3.5, .26, .9), z, .5, -.7)
    p.box((1.55, .25, z), (1.0, .4, .3), 8)
    for x, y in ((-2.1, .6), (2.1, .6), (0, -4.3)):
        p.disc((x, y, z), .2, .6, 7)
    return boxed(p, "X")


# Only in Walter Pike's drawers ----------------------------------------------------------

def seahorse(**_):
    p = Plate(12)
    z = 1.5
    spine = [(1.9, 4.6), (1.0, 5.0), (.2, 4.6), (.1, 3.7), (.5, 2.6), (.9, 1.4), (.8, .2), (.3, -1.0), (-.2, -2.2), (-.2, -3.3), (.4, -4.2), (1.3, -4.4), (1.9, -3.8), (1.7, -3.1), (1.1, -3.1), (1.0, -3.6)]
    ts = np.linspace(2, len(spine) - 1, 54)
    xs, ys = [q[0] for q in spine], [q[1] for q in spine]
    smooth = [(float(np.interp(t, range(len(spine)), gaussian_filter(np.array(xs), .5))), float(np.interp(t, range(len(spine)), gaussian_filter(np.array(ys), .5)))) for t in ts]
    widths = [np.interp(i, (0, 6, 16, 26, 34, 53), (.55, .6, 1.25, .75, .42, .14)) for i in range(54)]
    p.flesh([((*a, z), (*b_, z), wa * .95, wb * .95, .7) for (a, b_, wa, wb) in zip(smooth[::3], smooth[3::3], widths[::3], widths[3::3])], .1, .5)
    p.wire([(*q, z) for q in smooth], .07, 4)
    for i in range(1, 53):
        (x, y), (x1, y1) = smooth[i], smooth[min(53, i + 1)]
        n = math.hypot(x1 - x, y1 - y) + 1e-6
        nx, ny = -(y1 - y) / n, (x1 - x) / n
        w = widths[i]
        p.wire([(x + nx * w * q, y + ny * w * q + .06 * abs(q), z) for q in np.linspace(-1, 1, 7)], .035, 4.5)
        for s in (-1, 1):
            p.disc((x + nx * w * s, y + ny * w * s, z), .055, .3, 6)
    p.ball((.75, 4.7, z), (.85, .72, .5), .9)
    p.ring((.95, 4.85, z), .2, .05, 6)
    p.turned([(0, .3), (.7, .17), (1, .24)], (1.3, 4.6, z), (2.9, 4.1, z), 1.6, wall=.06)
    for a, long in ((100, .8), (130, .7), (70, .7), (155, .5)):
        p.wire([(.4, 5.2, z), (.4 + long * math.cos(math.radians(a)), 5.2 + long * math.sin(math.radians(a)), z)], .05, 5)
    for i in range(13):
        p.wire([(-.35, 1.9 - i * .1, z), (-1.5 + .02 * (i - 6) ** 2, 2.5 - i * .2, z)], .02, 6)
    p.marks("SEAHORSE. NO COMPLAINT", "R")
    return p.finish()


def tulips(**_):
    p = Plate(26)
    for i, (x, y, lean, s, z, open_) in enumerate(((-6.0, 6.6, -14, .92, 3, .9), (-1.2, 10.2, 3, 1.05, 6, .75), (4.2, 7.4, 13, 1.0, 4, 1.0), (7.6, 1.6, 30, .82, 7, 1.35), (.7, 2.6, -5, .85, 5, .8))):
        r = rot(z=-lean)

        def at(a, b_):
            return tuple((r @ np.array([a * s, b_ * s, 0]))[:2] + [x, y])
        foot = np.array([.6 + (i - 2) * .5, -15.5])
        stem = [(*(np.array(at(0, -3)) * (1 - t) ** 2 + 2 * t * (1 - t) * (np.array(at(0, -9)) * .7 + foot * .3) + foot * t * t), z) for t in np.linspace(0, 1, 26)]
        p.wire(stem, .34, .42)
        p.wire(stem, .23, -.2)
        for k, (c, w, h, dy) in enumerate(((-1.5 * open_, 1.9, 4.0, .5), (1.5 * open_, 1.9, 4.0, .5), (0, 2.2, 4.3, .5), (-.9 * open_, 1.9, 3.8, .3), (.9 * open_, 1.9, 3.8, .3), (0, 1.8, 3.9, .3))):
            tilt = -c * 9
            q = rot(z=tilt)
            leaf = [(w * math.sin(t * math.pi) ** .75 * (1 - .32 * t) * side, -3 + 2 * h * t) for side in (1,) for t in np.linspace(0, 1, 18)] + [(-w * math.sin(t * math.pi) ** .75 * (1 - .32 * t), -3 + 2 * h * t) for t in np.linspace(1, 0, 18)]
            pts = []
            for u, v in leaf:
                e = q @ np.array([u, v + 3, 0])
                pts.append(at(e[0] + c * .45, e[1] - 3))
            p.cut(pts, z, 1, .13, .4)
            p.wire([(*q2, z) for q2 in pts], .035, 1.0, closed=True)
            for v in np.linspace(-.7, .7, 7):
                p.wire([(*at(*((q @ np.array([v * w * math.sin(t * math.pi) ** .75 * (1 - .32 * t), 2 * h * t, 0]))[:2] + [c * .45, -3])), z) for t in np.linspace(.05, .93, 10)], .02, .8)
        for a in range(6):
            q = (a - 2.5) * .36
            p.wire([(*at(q * .3, -2.6), z), (*at(q * 1.5, .3), z)], .05, 1.4)
            p.ball((*at(q * 1.6, .9), z), (.16, .55, .2), 1.6, rot(z=-lean + q * 10))
        p.turned([(0, .3 * s), (.7, .42 * s), (1, .55 * s)], (*at(0, -2.8), z), (*at(0, .4), z), 1.0)
    for x0, x1, y1, w in ((-1.5, -9.6, -1, 1.5), (2.5, 9.6, -4.5, 1.4), (0, -4.6, .5, 1.2)):
        mid = np.array([(x0 + x1) / 2 + (x1 - x0) * .08, -9])
        path = [np.array([x0, -15.5]) * (1 - t) ** 2 + 2 * t * (1 - t) * mid + np.array([x1, y1]) * t * t for t in np.linspace(0, 1, 26)]
        left, right = [], []
        for i, q in enumerate(path):
            d = path[min(i + 1, 25)] - path[max(i - 1, 0)]
            d = d / (np.linalg.norm(d) + 1e-6)
            half = w * math.sin((i / 25) ** .8 * math.pi) ** .8 + .03
            left.append((q[0] - d[1] * half, q[1] + d[0] * half))
            right.append((q[0] + d[1] * half, q[1] - d[0] * half))
        p.cut(left + right[::-1], 4, 1, .17, .3)
        for k in np.linspace(0, 1, 13):
            p.wire([(a[0] * k + b_[0] * (1 - k), a[1] * k + b_[1] * (1 - k), 4) for a, b_ in zip(left, right)], .022, .7)
    p.marks("SIX OCLOCK. WARD FLOWERS", "R")
    return p.finish()


def telephone(**_):
    p = Plate(26)
    z = 6
    base = round_off([(-7.6, -7.2), (7.6, -7.2), (7.2, -4), (4.9, 1.5), (3.6, 3.2), (-3.6, 3.2), (-4.9, 1.5), (-7.2, -4)], 3)
    p.cut(base, z, 1, .5)
    p.wire([(x, y, z) for x, y in base], .2, .9, closed=True)
    p.disc((0, -2.5, z + 3), 3.7, .4, 1.4, hole=3.2)
    for i in range(10):
        a = math.radians(60 + i * 30)
        p.ring((2.55 * math.cos(a), -2.5 + 2.55 * math.sin(a), z + 3), .5, .08, 4)
    p.disc((0, -2.5, z + 3), 3.3, .15, 1.6, hole=1.3)
    p.spiral((0, -2.5, z + 2), .2, 1.1, 4, .05, 9)
    gear(p, .3, -2.4, z + 1.5, 1.2, 20, 2.6, .12, 3)
    for sx in (-1, 1):  # Bells, and the clapper between
        p.turned([(0, 1.75), (.3, 1.65), (.8, .9), (1, .15)], (sx * 3.9, -5.6, z - 2), (sx * 3.9, -5.6, z + .6), 3.4, wall=.12)
        p.ring((sx * 3.9, -5.6, z - 2), 1.75, .11, 3)
        p.disc((sx * 3.9, -5.6, z), .25, 1.6, 5)
        p.box((sx * 1.0, .9, z), (1.3, 2.4, 1.3), 2.0, edge=.3)  # Coils
        p.rod((sx * 3.1, 3.0, z), (sx * 3.4, 5.4, z), .38, 2.2)
        p.box((sx * 6.8, 6.6, z), (3.6, 2.4, 3.6), .35, edge=1.0)
        p.disc((sx * 6.8, 5.6, z), 1.6, .5, 1.8, rot(x=90))
        p.disc((sx * 6.8, 6.6, z), .9, 1.1, 2.6, rot(x=90))
    p.wire([(0, -.4, z), (0, -4.6, z)], .09, 8)
    p.ball((0, -4.9, z), .33, 9)
    grip = [(-7.4, 7.3), (-5.0, 8.7), (0, 9.3), (5.0, 8.7), (7.4, 7.3)]
    p.wire([(x, y, z) for x, y in grip], .85, .42, smooth=True)
    p.wire([(x, y, z) for x, y in grip], .06, 9, smooth=True)
    p.box((0, 3.6, z), (6.8, .4, 2), 2.0)
    path = [(-6.8 - 2.2 * math.sin(t * math.pi * 1.1), 5.2 - 12.6 * t) for t in np.linspace(0, 1, 160)]
    p.wire([(x + .33 * math.cos(i * 1.1), y + .1 * math.sin(i * 1.1), z) for i, (x, y) in enumerate(path)], .07, 3.6)
    p.words("WRONG NUMBER", 0, -9.2, .8, 1.2, "typed", z=z)
    p.marks("DUNLEAVY SWITCHBOARD", "R")
    return p.finish()


def umbrella(**_):
    p = Plate(34)
    z = 4
    r = rot(z=33)

    def at(x, y):
        return r @ np.array([x, y, 0]) + np.array([-.6, .6, z])
    p.wire([at(0, -10.5), at(0, 18.5)], .32, 3.4)
    p.rod(at(0, 18.5), at(0, 20.4), .24, 8, .14)
    hook = [at(0, -10.5)] + [at(-2.2 + 2.2 * math.cos(a), -13.0 - 2.4 * math.sin(a)) for a in np.linspace(0, math.pi * 1.05, 16)]
    p.wire(hook, .75, .55)
    for i in range(8):
        a = (i - 3.5) / 3.5
        rib_ = [at(.15 * a, 17.6), at(1.2 * a, 8), at(1.5 * a, -1), at(1.2 * a, -8.0)]
        p.wire(rib_, .1, 9)
        p.wire([at(.2 * a, 6.4), at(1.4 * a, 1.6 + abs(a))], .075, 9)
        p.ball(at(1.2 * a, -8.2), .16, 9)
    for w in (1.0, .75, .5):
        p.cut([tuple(at(x, y)[:2]) for x, y in ((-.4, 17.8), (.4, 17.8), (2.6 * w, 4), (2.9 * w, -5), (1.9 * w, -8.4), (-1.9 * w, -8.4), (-2.9 * w, -5), (-2.6 * w, 4))], z, 1, .13)
    p.spring(at(0, 3), at(0, 6.2), .42, 14, .05, 9)
    p.box(at(0, 6.4), (1.1, .8, 1.1), 3.4, r)
    # Rain, still in it
    for i in range(46):
        x, y = dice.uniform(-2.1, 2.1), dice.uniform(-13.5, -8.8)
        s = float(dice.uniform(.10, .24))
        q = at(x * 2.6, y - 1)
        p.ball(q, (s, s * 1.6, s), 1.5, steps=10)
    p.marks("LEFT ON THE STAIRS. WET", "R")
    return p.finish()


def egg(**_):
    p = Plate(9)
    z = 2.2
    p.turned([(0, .25), (.08, 1.15), (.22, 1.8), (.42, 2.18), (.62, 2.0), (.82, 1.3), (.95, .55), (1, .1)], (0, -2.9, z), (0, 2.9, z), 1.9, wall=.06, steps=100)
    p.ball((0, -.1, z), (1.95, 2.55, 1.95), .3)
    p.ball((0, 2.0, z), (.95, .6, .9), -.28)
    p.ball((0, -.55, z), 1.15, .25)
    # A very small staircase, going down.
    for i in range(12):
        a = i * .55
        y = 1.25 - i * .24
        p.wire([(0, y, z), (.8 * math.cos(a), y, z + .8 * math.sin(a))], .06, 5)
        p.wire([(.8 * math.cos(a), y, z), (.8 * math.cos(a), y + .4, z)], .022, 9)
    p.wire([(.8 * math.cos(i * .1), 1.65 - i * .0436, z) for i in range(62)], .03, 8)
    p.wire([(0, 1.5, z), (0, -1.7, z)], .07, 5)
    p.marks("BREAKFAST. UNOPENED", "R")
    return p.finish()


def slipper(**_):
    """A lady's shoe from the side: the steel in the arch, the nails in the heel."""
    p = Plate(28)
    z = 4
    sole = [(-9.6, 3.0), (-7.6, 2.6), (-4.4, .2), (-.4, -3.8), (3.0, -5.4), (7.6, -5.4), (9.6, -4.4)]
    top_ = [(9.6, -4.4), (8.6, -2.7), (5.4, -1.7), (2.4, .4), (.4, 1.7), (-3.4, 3.4), (-6.4, 6.9), (-8.8, 7.6), (-9.8, 5.6), (-9.6, 3.0)]
    out = round_off(sole + top_[1:-1], 2)
    p.cut(out, z, 1, .22, mottle=(.05, .5))
    p.wire([(x, y, z) for x, y in out], .13, 1.1, closed=True)
    p.wire([(x, y - .1, z) for x, y in [(-8, 2.6), (-6, 1.5), (-4.0, -.2), (-1.4, -2.9), (.4, -4.2)]], .2, 6, smooth=True)
    heel = [(-9.7, 2.8), (-6.4, 1.6), (-7.0, -1.6), (-7.7, -6.6), (-9.3, -6.6), (-9.0, -1.8)]
    p.cut(round_off(heel, 1), z, 2, .45, .5)
    p.wire([(-8.2, 2.4, z), (-8.4, -6.2, z)], .16, 7)
    p.cut(bar(-8.5, -6.75, 1.9, .3), z, 1, 5)
    for i in range(6):
        p.wire([(-9.1 + i * .42, 3.0 - i * .1, z), (-8.9 + i * .3, 1.0, z)], .05, 9)
    for i in range(15):
        x = 1.6 + i * .52
        p.wire([(x, -5.35 + .02 * max(0, i - 10) ** 2, z), (x, -4.9 + .02 * max(0, i - 10) ** 2, z)], .055, 9)
    p.box((4.2, -.9, z), (1.9, 1.5, .4), 5, rot(z=-32), wall=.2)
    p.wire([(4.2, -.2, z), (4.4, -1.7, z)], .08, 7)
    # Somebody has danced in it all night: one foot, small bones, faint.
    p.words("ONE OF A PAIR", 2, 9.2, .9, 1.1, "typed", z=0)
    p.marks("WHO DANCED HOME", "L", -1)
    return p.finish()


def fish(**_):
    p = Plate(27, shift=(.3, 0))
    z = 2.5
    body = round_off([(-10.4, .2), (-8.2, 2.2), (-4.2, 3.4), (1.2, 3.0), (6.4, 1.2), (8.4, .9), (11.6, 3.4), (10.9, .2), (11.4, -3.0), (8.4, -.7), (6.2, -1.0), (1.0, -3.0), (-4.4, -3.4), (-8.4, -2.0)], 3)
    p.cut(body, z, 1, .34, 1.4, mottle=(.05, .4))
    p.ball((-2.2, .3, z), (3.0, .85, .8), -.22, rot(z=-4))
    line = [(-6.4 + i * .5, .25 + .28 * math.sin(i * .16)) for i in range(31)]
    for i, (x, y) in enumerate(line):
        p.disc((x, y, z), .2, .5, 2.6)
        p.wire([(x - .2, y + .2, z), (x + .05, y, z), (x - .2, y - .2, z)], .07, 4)
        big = 2.7 * math.sin(min(1, (i + 3) / 14) * math.pi / 2) * (1 - max(0, i - 12) / 23)
        for s in (-1, 1):
            p.wire([(x, y, z), (x + .5, y + s * big * .55, z), (x + 1.25, y + s * big, z)], .045, 4.5)
    for i in range(18):
        p.wire([(-3.2 + i * .33, 3.0 - i * .03, z), (-2.6 + i * .42, 4.9 - .1 * i, z)], .04, 3)
    for i in range(9):
        for s in (-1, 1):
            p.wire([(8.9, .1, z), (11.5 - .12 * i, s * (.3 + i * .37) + .1, z)], .04, 3)
        p.wire([(2.2 + i * .28, -2.5, z), (2.7 + i * .32, -3.8 + i * .06, z)], .04, 3)
    p.ball((-8.0, .1, z), (2.0, 1.9, 1.0), .55)
    p.ring((-8.7, .7, z), .45, .12, 3.5)
    p.wire([(-6.6, 2.0, z), (-6.0, .2, z), (-6.7, -1.9, z)], .12, 3.4)
    p.wire([(-10.3, .1, z), (-8.8, -.7, z), (-7.2, -1.2, z)], .12, 3.4)
    # Its own supper: a wedding ring, a cork and a smaller fish.
    p.ring((-2.4, .2, z), .5, .1, 9, rot(x=40))
    small = [(-1.6 + i * .16, .4) for i in range(9)]
    for i, (x, y) in enumerate(small):
        p.wire([(x + .08, y - .24 + i * .012, z), (x, y, z), (x + .08, y + .24 - i * .012, z)], .03, 8)
    p.wire([(*q, z) for q in small], .04, 8)
    p.disc((0, -8.2, 1), 1, .1, .1)
    p.ring((0, 0, 0), 12.6, .22, .55)
    p.ring((0, 0, 0), 9.6, .1, .4)
    p.marks("FRIDAY SUPPER", "R")
    return p.finish()


OBJECTS = {
    "clock": clock, "box": box, "bear": bear, "violin": violin, "loaf": loaf, "musicbox": musicbox, "ship": ship, "suitcase": suitcase,
    "radio": radio, "pineapple": pineapple, "dollhouse": dollhouse, "tower": tower,
    "watch": watch, "bulb": bulb, "keys": keys, "glasses": glasses, "scissors": scissors, "harmonica": harmonica, "shell": shell, "corkscrew": corkscrew, "top": top, "padlock": padlock,
    "seahorse": seahorse, "tulips": tulips, "telephone": telephone, "umbrella": umbrella, "egg": egg, "slipper": slipper, "fish": fish,
}


# For the stereo viewer: twelve views of each, a few degrees apart, on one sheet.
TURNING = {"hand": 17, "shell": 26, "clock": 24, "ship": 24}
