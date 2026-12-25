#!/usr/bin/env python3
"""Shapes telephones: bodies with a dial, with keys, plain or for an office, and the handset.

  tools/assets/telephone_models.py [NAME...]    Makes all of them, or some, as art/models/telephone_NAME/

They stand on y = 0 and face +z. The shell is one material, "shell", which game/props/telephone_parts.gd
gives its color. The handset is a model of its own, so that it can be lifted: it lies along x with the
middle of its grip at the origin and its cups below. The colors are in the points.
"""
from food_models import *

PHONES = {}
SHELL = "#ffffff"


def phone(description):
    def keep(make):
        PHONES[make.__name__] = (make, description)
        return make
    return keep


def shell(thing):
    tint(thing, SHELL, 0.31)
    return thing


def body(wide, front, back, height, soft=0.03, columns=32):
    """A shell on a rounded base, whose top follows height(z)."""
    rows = [(1.0, 0.0), (1.012, 0.004), (1.0, 0.012), (0.985, 0.6), (0.965, 0.84), (0.93, 0.955), (0.87, 1.0), (0.72, 1.0), (0.5, 1.0), (0.25, 1.0), (0.0, 1.0)]
    middle, deep = (front + back) / 2, (front - back) / 2

    def edge(a):
        c, s_ = math.cos(a), math.sin(a)
        q = (abs(c) ** 5 + abs(s_) ** 5) ** -0.2
        return wide / 2 * c * q, deep * s_ * q

    def spot(j, i):
        q, up = rows[round(j * (len(rows) - 1))]
        x, z = edge(-math.tau * i)
        x, z = x * q, middle + z * q
        y = up if up in (0.0, 0.004, 0.012) else height(z) * up
        return (x, y, z)
    it = skin(len(rows) - 1, columns, spot)
    kit._outward(it)
    return shell(it)


def profile(points):
    def at(z):
        for (z0, y0), (z1, y1) in zip(points, points[1:]):
            if z <= z1:
                return y0 + (y1 - y0) * step(z0, z1, z) if abs(y1 - y0) < 0.012 else y0 + (y1 - y0) * max(0, min(1, (z - z0) / (z1 - z0)))
        return points[-1][1]
    return lambda z: sum(at(z + d) for d in (-0.012, -0.006, 0, 0.006, 0.012)) / 5


DESK = profile([(-0.2, 0.082), (-0.02, 0.086), (0.1, 0.03), (0.2, 0.03)])
TILT = math.degrees(math.atan2(0.056, 0.12))


def cradle(y, z, apart=0.052):
    """Two horns on each side that hold the handset, with a plunger between them."""
    for side in (-1, 1):
        for end in (-1, 1):
            horn = box([0.022, 0.026, 0.013], (side * apart, y - 0.004, z + end * 0.026), 0.005, 2, (end * -14, 0, 0))
            shell(horn)
        shell(box([0.026, 0.01, 0.066], (side * apart, y - 0.005, z), 0.004, 2))
        tint(box([0.009, 0.014, 0.02], (side * apart, y + 0.001, z), 0.002, 1), "#d8d4c8", 0.2)


def dial(at, turn, size=0.05):
    face = [shell(lathe([[0, 0], [size * 1.14, 0], [size * 1.16, 0.004], [size * 1.06, 0.007], [size * 1.0, 0.005], [0, 0.005]], sides=36))]
    face.append(tint(lathe([[0, 0], [size * 0.99, 0], [size * 0.99, 0.0012], [0, 0.0012]], (0, 0.0048, 0), 32), "#1b1a19", 0.4))
    wheel = lathe([[0, 0.0], [size * 0.93, 0.0], [size * 0.95, 0.0015], [size * 0.92, 0.0035], [size * 0.5, 0.0042], [size * 0.46, 0.006], [size * 0.42, 0.0062], [0, 0.0062]], (0, 0.0062, 0), 36)
    face.append(tint(wheel, "#efe8d6", 0.3))
    face.append(tint(cylinder(size * 0.36, 0.0008, (0, 0.0123, 0), 0.0, 24), "#f7f2e2", 0.7))
    for i in range(10):
        a = math.radians(-60 + 30 * i)
        x, z = math.cos(a) * size * 0.71, -math.sin(a) * size * 0.71
        face.append(tint(lathe([[0, 0], [size * 0.135, 0], [size * 0.15, 0.0007], [0, 0.0009]], (x, 0.0098, z), 12), "#26231f", 0.5))
        face.append(tint(cylinder(size * 0.05, 0.0003, (x, 0.0107, z), 0.0, 6), "#efe8d6", 0.6))
    stop = tube([(size * 0.9, 0.008, size * 0.42), (size * 0.78, 0.0165, size * 0.5), (size * 0.6, 0.0165, size * 0.46)], [0.0022, 0.0022, 0.0014], 6, steps=2)
    paint(stop, "#c9c8c2", 0.2, 0.9)
    for thing in face + [stop]:
        place(thing, at, turn)


def keys(at, turn, rows=4, columns=3, apart=(0.0215, 0.02)):
    face = [tint(box([apart[0] * columns + 0.012, 0.004, apart[1] * rows + 0.012], (0, 0, 0), 0.0015, 1), "#1b1a19", 0.4)]
    for r in range(rows):
        for c in range(columns):
            x, z = (c - (columns - 1) / 2) * apart[0], (r - (rows - 1) / 2) * apart[1]
            face.append(tint(box([0.0155, 0.0075, 0.0135], (x, 0.003, z), 0.0024, 1), "#efe8d6", 0.35))
            face.append(tint(box([0.005, 0.0004, 0.0052], (x, 0.0104, z), 0.0, 1), "#4a4640", 0.6))
    for thing in face:
        place(thing, at, turn)


@phone("A desk telephone with a dial, without its handset")
def dial_():
    body(0.196, 0.112, -0.1, DESK)
    dial((0, DESK(0.043) + 0.001, 0.043), (TILT, 0, 0))
    cradle(0.0905, -0.048)


@phone("A desk telephone with push buttons, without its handset")
def keys_():
    body(0.196, 0.112, -0.1, DESK)
    keys((0, DESK(0.043) - 0.0005, 0.043), (TILT, 0, 0))
    cradle(0.0905, -0.048)


@phone("A telephone with neither dial nor keys, without its handset")
def plain():
    body(0.196, 0.112, -0.1, DESK)
    cradle(0.0905, -0.048)


@phone("An office telephone whose handset lies along its left side, without it")
def office():
    top = profile([(-0.2, 0.066), (-0.07, 0.066), (0.1, 0.034), (0.2, 0.034)])
    body(0.212, 0.108, -0.104, top)
    tilt = math.degrees(math.atan2(0.032, 0.17))
    keys((0.036, top(-0.004) + 0.0005, -0.004), (tilt, 0, 0))
    for i in range(5): # Lines, with a lamp in each button.
        z = 0.076
        thing = tint(box([0.0165, 0.007, 0.012], ((i - 2) * 0.0205, 0, 0), 0.002, 1), "#c84a30" if i == 0 else "#f3ead0", 0.3)
        place(thing, (0.036, top(z) + 0.0005, z), (tilt, 0, 0))
    for end in (-1, 1): # Hollows for the cups, between two low walls.
        for side in (-1, 1):
            shell(box([0.009, 0.022, 0.05], (-0.055 + side * 0.031, top(end * 0.07) - 0.011, end * 0.07), 0.004, 2, (tilt, 0, 0)))
    tint(box([0.012, 0.012, 0.014], (-0.055, top(-0.05) - 0.003, -0.05), 0.003, 1), "#d8d4c8", 0.25)


@phone("A handset, along x with its cups below, 0.22 long")
def handset():
    def grip(j, i):
        t = (j - 0.5) * 2
        a = -math.tau * i
        x = t * 0.098
        y = 0.021 * (1 - abs(t) ** 2.4) - 0.004
        wide = 0.0135 + 0.0085 * step(0.62, 0.95, abs(t))
        tall = 0.0105 + 0.0035 * step(0.6, 0.95, abs(t))
        s_, c = math.sin(a), math.cos(a)
        flat = 0.82 if c < 0 else 1.0
        q = (abs(s_) ** 3 + abs(c) ** 3) ** (-1 / 3)
        close = 1 if 0 < j < 1 else 0.35
        return (x + math.copysign(0.003 if close < 1 else 0, t), y + c * tall * flat * q * close, s_ * wide * q * close)
    it = skin(14, 12, grip)
    kit._outward(it)
    shell(it)
    for side in (-1, 1):
        cup = lathe([[0, 0.016], [0.012, 0.015], [0.021, 0.01], [0.0255, 0.0], [0.0265, -0.01], [0.0262, -0.0135], [0.0285, -0.0145], [0.0288, -0.021], [0.026, -0.0245], [0.02, -0.0235], [0, -0.0215]], sides=22)
        kit._outward(cup)
        shell(cup)
        holes = [tint(cylinder(0.0014, 0.0004, (r * math.cos(k), -0.0236 + 0.0006 * (r < 0.01), r * math.sin(k)), 0.0, 5), "#1a1918", 0.8) for r, n in ((0.006, 5), (0.0125, 9)) for k in (math.tau * q / n for q in range(n))]
        for thing in [cup, *holes]:
            place(thing, (side * 0.087, 0.0, 0), (0, 0, side * 9))


if __name__ == "__main__":
    for name in sys.argv[1:] or [n.rstrip("_") for n in PHONES]:
        function, about = PHONES.get(name) or PHONES[name + "_"]
        start(7)
        function()
        save("telephone_" + name, about, made_by="tools/assets/telephone_models.py")
