"""The gallery round the comet's well on 62: a game played over the rail. The tosser stands
at the south rail, and its turning table on the floor of 61.

Run casino.py, which calls this. Both props are made after the floor's light was baked, so
they are lit by probes.
"""
from casino_kit import *

GOLD_EDGE = "#c79a52 r0.3 m0.6"


def orbit():
    # What stands still: a drum of walnut on a brass foot. The script puts the turning top on it.
    parts = [lathe([[0, 0], [0.46, 0], [0.46, 0.02], [0.4, 0.045], [0.14, 0.09], [0.1, 0.16], [0.09, 0.5], [0.13, 0.6], [0.3, 0.66], [0, 0.66]], 0, 0, 0, GOLD_EDGE, sides=40),
             lathe([[0.3, 0.65], [0.96, 0.69], [1.06, 0.71], [1.06, 0.8], [1.045, 0.815], [1.012, 0.815], [1.012, 0.78], [0, 0.78]], 0, 0, 0, WALNUT, sides=72),
             lathe([[1.058, 0.705], [1.068, 0.71], [1.068, 0.722], [1.058, 0.727]], 0, 0, 0, GOLD_EDGE, sides=72),
             lathe([[1.06, 0.8], [1.066, 0.806], [1.05, 0.821], [1.01, 0.821]], 0, 0, 0, GOLD_EDGE, sides=72)]
    for i in range(8): # Ribs on the foot.
        a = math.tau * i / 8
        parts.append(tube([[0.44 * math.sin(a), 0.03, 0.44 * math.cos(a)], [0.17 * math.sin(a), 0.2, 0.17 * math.cos(a)], [0.12 * math.sin(a), 0.5, 0.12 * math.cos(a)], [0.6 * math.sin(a), 0.68, 0.6 * math.cos(a)]], 0.012, WALNUT, sides=8))
    parts += [b(0.86, 0.84, 2.1, 0, 0, 0, "none", turn=[0, i * 45, 0], solid=True) for i in range(4)]
    return prop(parts, script="casino/gallery_orbit", moves=True)


def tosser():
    # A walnut pedestal with splayed feet, close behind the rail.
    parts = [b(0.26, 0.5, 0.2, 0, 0.42, 0, WALNUT, r=0.02), b(0.272, 0.024, 0.212, 0, 0.92, 0, GOLD_EDGE, r=0.006), b(0.272, 0.02, 0.212, 0, 0.41, 0, GOLD_EDGE, r=0.006),
             b(0.2, 0.07, 0.006, 0, 0.7, 0.0975, NIGHT, r=0.002), b(0.17, 0.05, 0.32, 0, 0.944, -0.09, WALNUT, r=0.014),
             starburst(0.07, 0.006, 0, 0.49, 0.1, GOLD_EDGE)]
    parts += splayed_legs(0.26, 0.2, 0.42)
    parts += [b(0.28, 1.0, 0.22, 0, 0, 0, "none", solid=True)]
    return prop(parts, script="casino/gallery_tosser", moves=True)


PROPS = {"casino_gallery_orbit": orbit(), "casino_gallery_tosser": tosser()}
X = -2.7


def place():
    return {"props": [P("gallery_orbit", "casino_gallery_orbit", X, 10.35), *on(1, P("gallery_tosser", "casino_gallery_tosser", X, 13.02))]}


VIEWS = []
