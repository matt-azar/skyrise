"""The films with bones in them. See xray_films.py."""
from xray_ray import *

FLESH, BONE, MARROW = .32, 1.75, .7  # Per centimeter.


def d2(angle, length):
    """Up is 0 degrees, and positive leans right."""
    return np.array([math.sin(math.radians(angle)) * length, math.cos(math.radians(angle)) * length, 0])


def long_bone(p, a, b, base, shaft, head, shell=.2, flat=.85, spongy=.5):
    """A long bone: dense walls along the shaft, thin walls and a fine mesh at the ends."""
    a, b = np.array(a, float), np.array(b, float)
    outline = [(0, base * .78), (.05, base), (.12, base * .97), (.24, shaft * 1.22), (.4, shaft * 1.02), (.55, shaft), (.7, shaft * 1.06), (.83, head * .88), (.92, head), (.97, head * .9), (1, head * .55)]
    hollow = [(t, max(.01, r - (shell * shaft * 2.6 * max(.0, 1 - (abs(t - .5) / .47) ** 2.2) + .03))) for t, r in [(q / 24, np.interp(q / 24, [o[0] for o in outline], [o[1] for o in outline])) for q in range(25)]]
    p.turned(outline, a, b, BONE * 1.25, flat=flat)
    p.turned(hollow, a + (b - a) * .015, b - (b - a) * .02, -BONE * 1.25 + MARROW, flat=flat, mottle=(.13, .09))
    for end, r, t in ((a, base, .1), (b, head, .9)):
        p.ball(a + (b - a) * t, (r * .8, r * .8, r * .6), BONE * spongy * .5, mottle=(.2, .1))


def short_bone(p, c, r, lean=0, k=1.0):
    """A lumpy little bone with a thin bright rim."""
    t = rot(z=-lean)
    r = np.array(r, float)
    a, b, e = dice.uniform(0, 6.3, 3)

    def of(grow):
        def sdf(q):
            q = (q @ t) / (r + grow)
            n = (np.abs(q) ** 2.6).sum(-1) ** (1 / 2.6)
            way = np.arctan2(q[..., 1], q[..., 0])
            return (n - 1 - .055 * np.sin(2 * way + a) - .05 * np.sin(3 * way + b) - .03 * np.sin(5 * way + e)) * (r.min() + grow)
        return sdf
    p.put(c, r.max() * 1.2, of(0), BONE * 1.15 * k)
    p.put(c, r.max() * 1.2, of(-.055), (-BONE * 1.15 + BONE * .55) * k, mottle=(.16, .11))


def carpals(p, o, s=1.0):
    """The eight small bones of a left wrist seen from the back, thumb to the right."""
    for c, r, lean in (
        ((.05, .3, .1), (.72, 1.08, .7), -4), ((-1.12, .2, .05), (.68, .82, .6), 14), ((-1.86, -.72, .0), (.52, .66, .5), 36), ((-1.75, -1.0, .55), (.38, .42, .35), 0),
        ((-.62, -1.2, .05), (.74, .6, .6), 6), ((.92, -.86, .1), (.56, 1.02, .5), 38), ((1.95, .02, .3), (.68, .6, .5), 25), ((1.2, .66, .0), (.52, .5, .45), 10)):
        short_bone(p, np.array(c) * s + o, np.array(r) * s, lean)


FINGERS = {  # Where each begins, its lean, and its bones: length, base, shaft and head half widths.
    "index": ((1.32, 1.25), 9, [(6.7, .78, .4, .72), (4.0, .74, .43, .58), (2.35, .62, .36, .48), (1.7, .48, .24, .32)], 2),
    "middle": ((.12, 1.42), 1, [(6.5, .74, .4, .74), (4.5, .75, .44, .6), (2.85, .64, .38, .5), (1.85, .5, .25, .34)], 0),
    "ring": ((-.92, 1.2), -7, [(5.8, .6, .35, .66), (4.2, .7, .41, .56), (2.75, .6, .36, .47), (1.85, .48, .24, .33)], 1),
    "little": ((-1.72, .78), -17, [(5.3, .62, .34, .6), (3.35, .6, .36, .47), (1.95, .5, .31, .4), (1.65, .4, .2, .28)], 3),
    "thumb": ((2.35, .3), 40, [(4.6, .78, .48, .74), (3.2, .72, .42, .58), (2.3, .58, .28, .38)], -9),
}


def hand_bones(p, at=(0, 0), z=1.3, only=None, bend=None, small=1.0):
    """Returns the flesh, and the points of each finger from the wrist to the tip."""
    o = np.array([at[0], at[1], z])
    flesh = []
    ends = {}
    for name, ((x, y), lean, bones, curl) in FINGERS.items():
        here = o + np.array([x, y, 0]) * small
        path = [here]
        angle = lean
        for i, (length, base, shaft, head) in enumerate(bones):
            step = d2(angle, length * small)
            end = here + step
            tip = i == len(bones) - 1
            long_bone(p, here, end, base * small, shaft * small, head * small, .22 if not tip else .16)
            if tip:  # The small tuft at a fingertip.
                p.ball(end - step * .06, np.array([head * 1.12, head * .72, head * .5]) * small, BONE * .75, rot(z=-angle), mottle=(.2, .1))
            elif i == 0 and name != "thumb":
                p.ball(end, np.array([head * .84, head * .8, head * .75]) * small, BONE * .35, mottle=(.15, .1))
            wide = (.98 if name != "little" else .84) - (.1 if i == len(bones) - 1 else 0)
            if i > 0 or name == "thumb":
                flesh.append((here - step * .05, end + (d2(angle, .2) if tip else 0 * step), wide * small * (1.05 if i <= 1 else 1), wide * small * (.86 if tip else .95), .92))
            here = end + d2(angle, .17 * small)
            path.append(here)
            angle += curl * .7
        ends[name] = path
    for x, y in ((.55, -.55), (-.45, -.5)):  # Two little seeds by the thumb's joint.
        q = ends["thumb"][1] + np.array([x * .6, y * .3 - .25, .3]) * small
        p.ball(q, .2 * small, BONE * .9)
    carpals(p, o, small)
    s = small
    # The palm, the ball of the thumb and the wrist.
    flesh += [(o + np.array(a) * s, o + np.array(b) * s, ra * s, rb * s, f) for a, b, ra, rb, f in (
        ((1.3, .5, 0), (1.95, 6.9, 0), 1.35, 1.15, .95), ((.1, .5, 0), (.25, 7.0, 0), 1.45, 1.25, .95), ((-1.0, .4, 0), (-1.55, 6.3, 0), 1.35, 1.15, .95), ((-1.6, .2, 0), (-2.9, 4.9, 0), 1.25, 1.0, .95),
        ((1.6, -.6, .3), (4.6, 3.3, .3), 1.35, 1.1, 1), ((0, -2.4, 0), (0, .5, 0), 2.3, 2.2, .8), ((.1, -13, 0), (0, -2.6, 0), 2.9, 2.3, .85))]
    return flesh, ends, o


def forearm(p, o, s=1.0, crack=False):
    """Radius on the thumb's side and ulna beside it."""
    top = o + np.array([.62, -2.0, 0]) * s
    p.turned([(0, .6), (.35, .62), (.6, .72), (.78, .98), (.9, 1.34), (.96, 1.45), (.985, 1.36), (1, .95)], top + np.array([.3, -13, 0]) * s, top, BONE * 1.2, flat=.72)
    p.turned([(0, .34), (.35, .36), (.6, .5), (.78, .84), (.9, 1.27), (.96, 1.38), (.985, 1.28), (1, .8)], top + np.array([.3, -13, 0]) * s, top + np.array([0, -.08, 0]), -BONE * .75, flat=.7, mottle=(.13, .11))
    p.turned([(0, .42), (.5, .32), (1, .12)], top + np.array([1.1, -.55, .1]) * s, top + np.array([1.3, .5, .1]) * s, BONE * .8, caps=True)
    low = o + np.array([-1.5, -2.35, 0]) * s
    p.turned([(0, .55), (.5, .52), (.82, .56), (.93, .84), (.97, .86), (.99, .74), (1, .45)], low + np.array([-.35, -13, 0]) * s, low, BONE * 1.2, flat=.9)
    p.turned([(0, .28), (.5, .27), (.82, .34), (.93, .77), (.97, .79), (.99, .66), (1, .35)], low + np.array([-.35, -13, 0]) * s, low + np.array([0, -.08, 0]), -BONE * .75, flat=.9, mottle=(.13, .11))
    p.turned([(0, .22), (1, .13)], low + np.array([-.55, -.3, 0]) * s, low + np.array([-.62, .38, 0]) * s, BONE, caps=True)


def hand(turn=None, **size):
    p = Plate(23.5, turn=turn, about=(0, 0, 1.6), **size)
    p.suited = True
    flesh, ends, o = hand_bones(p, (-.6, -6.4))
    forearm(p, o)
    p.flesh(flesh, .55, FLESH, steps=40, mottle=(.05, .35))
    # A ring nobody put on.
    a, b = ends["ring"][1], ends["ring"][2]
    c = a + (b - a) * .42
    p.ring(c, .92, .12, 9, rot(x=76))
    way = (b - a) / np.linalg.norm(b - a)
    p.ball(c + way * .28 + np.array([0, 0, .9]), (.3, .26, .24), 8)
    for q in range(6):
        p.ball(c + way * .28 + np.array([.33 * math.cos(q), .3 * math.sin(q), .84]), .07, 14)
    if turn is None and not size:
        p.marks("VISITOR 7", "L")
    return p.finish()


def wrist():
    p = Plate(13)
    o = np.array([-.4, 1.6, 1.4])
    flesh, _, _ = hand_bones(p, (-.4, 1.6), 1.4)
    # The radius, broken across and set a little out of line.
    top = o + np.array([.62, -2.0, 0])
    a = top + np.array([.12, -2.1, 0])
    p.turned([(0, .9), (.4, 1.1), (.72, 1.36), (.92, 1.46), (.97, 1.36), (1, .95)], a + np.array([.1, -.05, 0]), top, BONE * 1.2, flat=.72)
    p.turned([(0, .72), (.4, .98), (.72, 1.28), (.92, 1.39), (.97, 1.28), (1, .8)], a + np.array([.1, .05, 0]), top + np.array([0, -.08, 0]), -BONE * .75, flat=.7, mottle=(.13, .11))
    low = a + np.array([-.16, .1, .25])
    p.turned([(0, .62), (.7, .74), (.95, .9), (1, .86)], low + np.array([.2, -9, 0]), low, BONE * 1.25, flat=.75)
    p.turned([(0, .34), (.7, .46), (.95, .72), (1, .7)], low + np.array([.2, -9, 0]), low, -BONE * .8, flat=.72, mottle=(.13, .11))
    for q in range(7):  # A few splinters along the break.
        p.ball(a + np.array([-.85 + q * .3, .1 * math.sin(q * 2.3), .5]), (.16, .05, .1), BONE * 1.6, rot(z=q * 47))
    p.turned([(0, .42), (.5, .32), (1, .12)], top + np.array([1.1, -.55, .1]), top + np.array([1.3, .5, .1]), BONE * .8, caps=True)
    ulna = o + np.array([-1.5, -2.35, 0])
    p.turned([(0, .55), (.5, .52), (.82, .56), (.93, .84), (.97, .86), (.99, .74), (1, .45)], ulna + np.array([-.35, -13, 0]), ulna, BONE * 1.2, flat=.9)
    p.turned([(0, .28), (.5, .27), (.82, .34), (.93, .77), (.97, .79), (.99, .66), (1, .35)], ulna + np.array([-.35, -13, 0]), ulna + np.array([0, -.08, 0]), -BONE * .75, flat=.9, mottle=(.13, .11))
    p.turned([(0, .22), (1, .13)], ulna + np.array([-.55, -.3, 0]), ulna + np.array([-.62, .38, 0]), BONE, caps=True)
    p.flesh(flesh, .55, FLESH, steps=40, mottle=(.05, .35))
    # The splint: a board and three buckles.
    p.box((3.9, -4.5, .3), (1.1, 11, .4), .16)
    for y in (-2.2, -5.2):
        p.cut([(-4.4, y - .28), (4.6, y - .28), (4.6, y + .28), (-4.4, y + .28)], 2, 1, .22)
        for dx, dy, w, h in ((0, .42, .9, .1), (0, -.42, .9, .1), (-.42, 0, .1, .9), (.42, 0, .1, .9), (0, 0, .1, .8)):
            p.box((-3.6 + dx, y + dy, 2.6), (w, h, .1), 9)
    p.marks("RENNER O. 2", "L")
    return p.finish()


def spine(p, x, y, n, z=0, tall=3.4, wide=2.4, grow=1.0):
    for i in range(n):
        c = np.array([x, y - i * tall, z])
        w = wide * grow ** i
        r = w / 2 * 1.05
        p.turned([(0, r * 1.12), (.12, r * 1.05), (.5, r * .93), (.88, r * 1.05), (1, r * 1.12)], c - [0, tall * .41, 0], c + [0, tall * .41, 0], BONE * .2, mottle=(.13, .3))
        for sx in (-1, 1):
            p.ring(c + [sx * r * .62, tall * .12, -1], w * .15, .1, BONE * .8)
            p.rod(c + [sx * r * .8, tall * .1, -1], c + [sx * r * 2.0, tall * .16, -1.2], .38, BONE * .34, .22)
        p.rod(c + [0, tall * .1, -2.4], c + [0, -tall * .3, -2.8], .3, BONE * .4, .42)
        for e in (-1, 1):  # The bright edges of each plate.
            p.wire([(x + q * r, c[1] + e * tall * .41, z) for q in np.linspace(-1.08, 1.08, 8)], .09, BONE * 1.2)


def rib(p, sx, y, across, deep, drop, start, end, r=.52, k=1.0):
    path = []
    for t in np.linspace(start, end, 34):
        path.append((sx * across * math.sin(t) ** .82, y - drop * (1 - math.cos(t)) / 2 + .8 * math.sin(t * 2), deep - deep * math.cos(t)))
    p.wire(path, r, BONE * .62 * k)
    p.wire(path, r * .72, -BONE * .4 * k)


def chest(name, bed, rails=False, window=False):
    p = Plate(40, eye=(0, 0, 180))
    p.ball((0, -6, 9), (18.5, 30, 10.5), .085)
    for sx in (-1, 1):
        p.ball((sx * 17.5, 17.5, 8), (8, 5.5, 6), .1)
        # Lungs are mostly air.
        p.ball((sx * 7.6, 2.5, 9), (6.0, 14.0, 8.4), -.08, rot(z=sx * 5))
        for i in range(10):
            across = 7.6 + 6.6 * math.sin(min(1, (i + 1) / 6.5) * math.pi / 2)
            rib(p, sx, 17.0 - i * 2.75, across, 8.4, 5.5 + i * .85, .22, 2.45 - max(0, i - 6) * .28)
        # Collar bones and shoulder blades.
        p.wire([(sx * (1.7 + 13 * t), 14.2 + 2.6 * t + 1.1 * math.sin(t * 6.3), 15) for t in np.linspace(0, 1, 20)], .72, BONE * .62)
        p.wire([(sx * (1.7 + 13 * t), 14.2 + 2.6 * t + 1.1 * math.sin(t * 6.3), 15) for t in np.linspace(.04, .96, 20)], .5, -BONE * .38)
        p.cut([(sx * x, y) for x, y in ((13.2, 13.8), (15.6, 14.2), (16.4, 11), (14.6, 2), (13.6, .4), (12.6, 5))], 3, 1, .32, 1.2)
        p.ball((sx * 18.2, 14.0, 7), 2.3, BONE * .26, mottle=(.1, .3))
        p.rod((sx * 18.6, 12.5, 7), (sx * 20.6, -4, 7), 1.3, BONE * .5)
    spine(p, 0, 19, 13, 3, 3.15, 2.5, 1.02)
    p.ball((1.9, -4.6, 11), (5.8, 7.6, 5), .13, rot(z=38))  # The heart, a little to the left.
    p.ball((1.6, 4.4, 11), (2.6, 5, 3), .09)
    for sx, y in ((-1, -15.5), (1, -17.2)):
        p.ball((sx * 8.2, y - 5, 9), (9.6, 9.4, 9), .075)
    pale = 1.1 if rails else .7
    # Vessels: ordinary branches, and in Mr. Tull's case a railway.
    for sx in (-1, 1):
        for i, (angle, length) in enumerate(((60, 9), (25, 11), (100, 8.5), (128, 11), (150, 12))):
            x, y = sx * 2.7, .8
            path = [(x, y, 9)]
            a = angle
            for k in range(6):
                if not rails:
                    a += (-14, 11, -6)[k % 3]
                elif k in (2, 4):
                    a = round((a + 45) / 45) * 45 if k == 2 else a - 45
                elif k == 0:
                    a = round(a / 45) * 45
                x += sx * math.sin(math.radians(a)) * length / 6
                y += math.cos(math.radians(a)) * length / 6
                path.append((x, y, 9))
            if not rails:
                p.wire(path, .2, pale)
                p.wire(path[:4], .3, pale)
                for q in (2, 3, 4):
                    bx, by, _ = path[q]
                    p.wire([(bx, by, 9), (bx + sx * 1.6, by - 1.2 + .7 * q, 9), (bx + sx * 2.6, by - 2.4 + 1.1 * q, 9)], .12, pale)
            else:
                run = []
                for (x0, y0, _), (x1, y1, _) in zip(path, path[1:]):
                    run += [(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, x1 - x0, y1 - y0) for t in np.linspace(0, 1, 9)[:-1]]
                for off in (-.17, .17):
                    p.wire([(x0 - off * dy / math.hypot(dx, dy), y0 + off * dx / math.hypot(dx, dy), 9) for x0, y0, dx, dy in run], .045, pale * 4)
                for x0, y0, dx, dy in run[1::2]:
                    n = math.hypot(dx, dy)
                    p.wire([(x0 - .3 * dy / n, y0 + .3 * dx / n, 9), (x0 + .3 * dy / n, y0 - .3 * dx / n, 9)], .04, pale * 3)
                for q in (2, 4, 6):  # Stations.
                    p.ring((path[q][0], path[q][1], 9), .34, .09, pale * 3.4)
    if window:
        lit_window(p, 4.4, -4.6, 2.0, 12, 3.6)
    p.marks(name + " " + bed, "R", -1)
    return p.finish()


def lit_window(p, x, y, high, z=0, mu=4.2):
    """Four panes with a light on behind them, and a sill."""
    w, h = high * .33, high * .47
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = x + sx * high * .2, y + sy * high * .27
            p.cut([(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w / 2, cy + h / 2), (cx - w / 2, cy + h / 2)], z, 1, mu)
    p.cut([(x - high * .46, y - high * .6), (x + high * .46, y - high * .6), (x + high * .46, y - high * .54), (x - high * .46, y - high * .54)], z, 1, mu * .6)
    glow = np.zeros_like(p.tau)
    px, py, _ = p.spot((x, y, z))
    yy, xx = np.mgrid[0:p.h, 0:p.w]
    glow = np.exp(-((xx - px) ** 2 + (yy - py) ** 2) / (2 * (high * 1.1 / p.cm) ** 2))
    p.tau += (glow * .5).astype(np.float32)


def ivy():
    p = Plate(28)
    p.suited = True
    lit_window(p, 3.1, 2.4, 1.5)
    p.marks("IVY 9", "R")
    return p.finish()


def quill():
    p = Plate(38, eye=(0, 0, 180))
    p.ball((0, -2, 9), (17.5, 34, 10), .115, mottle=(.04, 2))
    spine(p, 0, 17, 7, 4, 4.3, 3.7, 1.03)
    for sx in (-1, 1):
        for i in range(4):
            rib(p, sx, 21 - i * 3.3, 13.8 - i * .6, 8, 9 + i * .7, .25, 2.0 - i * .22, .6)
        # The wings of the pelvis.
        p.cut([(sx * x, y) for x, y in ((2.6, -13.5), (4.5, -10.4), (8, -7.6), (11.5, -7), (13.8, -8.8), (14.2, -12), (12.4, -16), (10.5, -20), (8, -24), (4, -24), (4.6, -18.5))], 7, 1, .62, 1.6, mottle=(.1, .3))
        p.wire([(sx * x, y, 7) for x, y in ((4.5, -10.4), (6.1, -8.8), (8, -7.6), (9.8, -7.1), (11.5, -7), (12.9, -7.6), (13.8, -8.8), (14.2, -12), (13.4, -14.3))], .3, BONE * .5)
    p.cut([(-3.4, -12.6), (3.4, -12.6), (2.2, -19), (0, -23), (-2.2, -19)], 5, 1, .55, 1.5, mottle=(.1, .3))
    # The stomach, with a bubble of air at the top.
    p.flesh([((7.6, 9.6, 11), (7.4, 4.5, 11), 4.0, 3.6, .8), ((7.4, 4.5, 11), (3.4, .2, 11), 3.4, 2.4, .8), ((3.4, .2, 11), (-2.2, .6, 11), 2.3, 1.3, .8)], 1.5, .05)
    p.ball((7.7, 10.8, 11), (3.3, 2.6, 2.4), -.1)
    for x, y, r in ((-9, -2, 1.5), (-10.4, 2.4, 1.2), (-8.2, -5.4, 1.3), (9.5, -4.4, 1.2), (5.0, -6, .9)):
        p.ball((x, y, 11), r, -.09)
    winding_key(p, (5.5, 4.2, 11), 34, 1.0)
    p.disc((3.1, 1.2, 11), .75, .14, 7, rot(x=20, y=12), hole=.16, teeth=14)
    p.marks("QUILL B. 1", "R", -1)
    return p.finish()


def winding_key(p, c, lean, s, mu=6.5):
    """A clock key: a pipe, a collar and two flat wings."""
    c = np.array(c, float)
    way = d2(lean, 1)
    side = d2(lean + 90, 1)
    p.turned([(0, .42 * s), (1, .42 * s)], c - way * 2.6 * s, c + way * .4 * s, mu)
    p.turned([(0, .24 * s), (1, .24 * s)], c - way * 2.62 * s, c - way * 1.0 * s, -mu)
    p.turned([(0, .58 * s), (1, .58 * s)], c + way * .3 * s, c + way * .75 * s, mu)
    for k in (-1, 1):
        q = c + way * 1.35 * s + side * k * .86 * s
        p.ring(q, .8 * s, .22 * s, mu)
        p.disc(q, .75 * s, .14 * s, mu, hole=.3 * s)


def ankle():
    """A left foot from the side, the toes to the right."""
    p = Plate(27, shift=(1.4, 1.5))
    z = 4.0
    # Shin bones
    p.turned([(0, 1.35), (.45, 1.2), (.75, 1.45), (.9, 2.0), (.97, 2.15), (.995, 1.9), (1, 1.6)], (-3.6, 17, z), (-3.0, 2.9, z), BONE * .62)
    p.turned([(0, .8), (.45, .7), (.75, 1.05), (.9, 1.8), (.97, 1.98), (.995, 1.75), (1, 1.4)], (-3.6, 17, z), (-3.0, 2.98, z), -BONE * .42, mottle=(.1, .15))
    p.turned([(0, .62), (.6, .5), (.88, .72), (.96, .85), (1, .4)], (-5.6, 17, z + 2), (-4.3, 1.2, z + 2), BONE * .5)
    p.turned([(0, .34), (.6, .24), (.88, .5), (.96, .66), (1, .3)], (-5.6, 17, z + 2), (-4.3, 1.4, z + 2), -BONE * .3)

    def flat(points, mu=1.5, thick=1.0):
        pts = round_off(points)
        p.cut(pts, z, thick, mu, .55, mottle=(.09, .16))
        p.wire([(x, y, z) for x, y in pts], .07, BONE * .9, closed=True)
    flat([(-5.1, 1.1), (-3.9, 2.5), (-1.9, 2.7), (-.6, 1.5), (.7, 1.0), (1.2, -.3), (.2, -1.0), (-1.4, -.5), (-3.0, -.9), (-4.6, -.2)])  # Talus
    flat([(-8.2, -1.6), (-7.4, -.5), (-4.9, -.6), (-3.2, -1.2), (-1.5, -.8), (.2, -1.4), (.4, -2.9), (-1.8, -3.5), (-4.2, -4.3), (-6.8, -5.6), (-8.4, -5.2), (-8.9, -3.4)])  # Heel
    flat([(1.35, 1.0), (2.4, .9), (2.7, -.6), (2.2, -1.5), (1.4, -.7)])
    flat([(.7, -1.6), (2.6, -1.5), (3.1, -2.6), (2.6, -3.6), (.7, -3.1)])
    flat([(2.65, .8), (4.7, .3), (4.8, -1.6), (3.0, -1.4)], .9)
    flat([(2.9, -1.4), (4.6, -1.6), (4.5, -2.9), (3.3, -2.9)], .8)
    for i, (x0, y0, x1, y1) in enumerate(((4.7, -.6, 9.9, -4.0), (4.6, -.9, 9.8, -4.3), (4.4, -1.6, 9.4, -4.6), (4.2, -2.3, 8.9, -4.9), (3.2, -3.0, 8.3, -5.2))):
        k = .92 if i == 0 else .66
        a, b = np.array([x0, y0, z - 1 + i * .7]), np.array([x1, y1, z - 1 + i * .7])
        long_bone(p, a, b, .8 * k, .5 * k, .78 * k, spongy=.2)
        c = b + (b - a) / np.linalg.norm(b - a) * .16
        e = c + np.array([2.3 - i * .25, -.35, 0])
        long_bone(p, c, e, .68 * k, .4 * k, .5 * k, .16, spongy=.2)
        if i < 4:
            long_bone(p, e + [.15, 0, 0], e + [1.3 - i * .12, .05, 0], .52 * k, .3 * k, .4 * k, .14, spongy=.2)
    p.flesh([((-3.8, 18, z), (-3.6, 5, z), 4.4, 3.4, .9), ((-3.6, 5, z), (-4.6, -1.5, z), 3.4, 3.4, .8), ((-4.6, -1.5, z), (-6.4, -3.6, z), 3.6, 3.0, .8), ((-3.4, .5, z), (4.4, -2.0, z), 3.3, 2.7, .8), ((4.4, -2.2, z), (10.8, -5, z), 2.7, 1.35, .9), ((-6, -4.4, z), (9.6, -5.2, z), 2.0, 1.3, .9), ((10.4, -4.9, z), (12.6, -5.2, z), 1.35, 1.0, .9)], 1.2, .24, steps=36, mottle=(.05, .5))
    p.ball((-4.9, .6, z + 3), (3.2, 2.6, 1.6), .1)  # Swelling
    p.marks("LINDGREN A. 8", "L", .9)
    return p.finish()


def round_off(points, times=3):
    """Cuts the corners off an outline."""
    pts = [np.array(q, float) for q in points]
    for _ in range(times):
        pts = [q for a, b in zip(pts, pts[1:] + pts[:1]) for q in (a * .78 + b * .22, a * .22 + b * .78)]
    return [tuple(q) for q in pts]


def empty():
    p = Plate(28)
    p.suited = True
    p.marks("NO SUBJECT", "R")
    return p.finish()


def smudge():
    """Something small nobody has a film of: a soft shape with a seam and a screw."""
    p = Plate(20)
    p.box((0, 0, 3), (6.4, 9, 3.4), .32, rot(z=14), edge=1.1, mottle=(.08, .4))
    p.box((0, 0, 3), (5.8, 8.4, 2.8), -.2, rot(z=14), edge=.9)
    p.rod((1.2, 2, 3), (-.6, -2.4, 3), .14, 5)
    p.disc((1.3, 2.3, 3), .5, .2, 6)
    p.marks("PROPERTY OF VISITOR", "R")
    return p.finish()


BODY = {
    "hand": hand, "renner": wrist, "quill": quill, "lindgren": ankle, "ivy": ivy, "empty": empty, "thing": smudge,
    "tull": lambda: chest("TULL D.", "3", rails=True), "chest": lambda: chest("VISITOR", "7", window=True),
}
