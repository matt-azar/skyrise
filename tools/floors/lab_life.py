"""Life sciences, on the secret lab's south-east side: the laboratory and, south of it, the
room where Specimen 9 lives in a large glazed habitat with its door left open.

The habitat's plan is also in game/props/secret_lab/life_nine.gd, which walks around in it, so
change the two together. Its middle is HABITAT, and it is 6.1 by 4.4 m.
"""
from lab_kit import *

HABITAT = (16.78, 12.63)
W, D, HIGH = 3.05, 2.2, 2.45 # Half its width and depth, and the height of its glass
LINO, OAK, CHROME, CANVAS = "#5b5f52 r0.35", "#8a6440 r0.6", "#c4c8ca r0.2 m0.9", "#6d6c4c r0.95"
ENAMEL, SOFT, TAN = "#e4dfcd r0.4", "#cfc7ae r0.6", "#c9bd9e r0.8"
S_ = "secret_lab/"


def cabinet(w, d, h, x=0, z=0, doors=2, drawers=0, top=LINO, base=0.09):
    """An enamel bench with a toe space, seams, handles and a lipped top. The front faces +Z."""
    out = [s(w, h - base - 0.04, d, x, base, z, IVORY, r=0.008), b(w - 0.06, base, d - 0.12, x, 0, z - 0.02, DARK),
           s(w + 0.04, 0.04, d + 0.04, x, h - 0.04, z + 0.005, top, r=0.01), b(w + 0.042, 0.007, d + 0.042, x, h - 0.043, z + 0.005, ALUMINUM)]
    n = max(doors, 1)
    face = z + d / 2
    top_of = h - 0.07
    rows = 0.17 if drawers else 0
    for i in range(n):
        px = x - w / 2 + (i + 0.5) * w / n
        if drawers:
            out += [b(w / n - 0.03, 0.14, 0.014, px, top_of - 0.15, face, SAND, r=0.005), *pull(px, top_of - 0.075, face + 0.007)]
        out += [b(w / n - 0.03, top_of - rows - base - 0.03, 0.014, px, base + 0.015, face, SAND, r=0.005), *pull(px, top_of - rows - 0.08, face + 0.007)]
    return out


def pull(x, y, z, w=0.11):
    return [tube([[-w / 2, 0, 0], [-w / 2 + 0.006, 0, 0.026], [w / 2 - 0.006, 0, 0.026], [w / 2, 0, 0]], 0.0055, CHROME, x, y, z, sides=6)]


def screws(places, z, size=0.009):
    return [cyl(size, 0.004, x, y - 0.002, z, STEEL, turn=[90, 0, 0]) for x, y in places]


def plate(w, h, x, y, z, mat=ALUMINUM):
    return [b(w, h, 0.004, x, y, z, mat, r=0.0015), *screws([(x + i * (w / 2 - 0.012), y + h / 2 + j * (h / 2 - 0.012)) for i in (-1, 1) for j in (-1, 1)], z + 0.002, 0.007)]


def flask(x, y, z, r, mat, liquid):
    return [lathe([[0, 0], [r, 0], [r * 1.02, 0.004], [r * 0.9, r * 0.55], [r * 0.26, r * 1.75], [r * 0.25, r * 2.3], [r * 0.32, r * 2.35]], x, y, z, liquid, sides=16)]


def glass_wall():
    """The habitat's frame and glass: north, and west with the door and the hatch in it."""
    out, posts = [], []
    frame = lambda w, h, d, x, y, z: s(w, h, d, x, y, z, ALUMINUM, r=0.006)
    # Curb and head
    out += [s(2 * W + 0.1, 0.12, 0.1, 0, 0, -D, ENAMEL, r=0.01), frame(2 * W + 0.1, 0.09, 0.09, 0, HIGH, -D)]
    for a, c in ((-D, -0.55), (0.55, D)):
        out += [s(0.1, 0.12, c - a, -W, 0, (a + c) / 2, ENAMEL, r=0.01)]
    out += [frame(0.09, 0.09, 2 * D, -W, HIGH, 0), b(0.1, 0.012, 1.1, -W, 0, 0, ALUMINUM)]
    out += [b(2 * W + 0.1, 0.016, 0.104, 0, 0.09, -D, SAND), b(2 * W + 0.12, 0.035, 0.1, 0, HIGH + 0.09, -D, SAND), b(0.1, 0.035, 2 * D, -W, HIGH + 0.09, 0, SAND)]
    for x in (-W, -W + 1.525, 0, W - 1.525, W - 0.03):
        out.append(frame(0.055, HIGH - 0.12, 0.055, x, 0.12, -D))
        out += [b(0.03, HIGH - 0.12, 0.008, x, 0.12, -D - 0.03, RUBBER)]
    for z in (-0.575, 0.575, D - 0.03):
        out.append(frame(0.055, HIGH - 0.02, 0.055, -W, 0.02, z))
    out.append(frame(0.05, 0.06, 1.1, -W, 2.03, 0)) # Over the door
    # Glass
    out.append(s(2 * W, HIGH - 0.12, 0.012, 0, 0.12, -D, GLASS))
    out.append(s(0.012, HIGH - 0.12, D - 0.6, -W, 0.12, (0.6 + D) / 2, GLASS))
    out.append(s(0.012, HIGH - 0.47, D - 0.6, -W, 0.47, -(0.6 + D) / 2, GLASS))
    out.append(b(0.012, HIGH - 2.09, 1.1, -W, 2.09, 0, GLASS))
    # The hatch at z -1.45
    out += [frame(0.07, 0.04, D - 0.6, -W, 0.43, -(0.6 + D) / 2)]
    for a, c in ((-D + 0.03, -1.67), (-1.23, -0.6)):
        out.append(s(0.03, 0.32, c - a, -W, 0.12, (a + c) / 2, ENAMEL))
    for z in (-1.67, -1.23):
        out.append(b(0.12, 0.34, 0.02, -W, 0.1, z, YELLOW))
    out.append(b(0.12, 0.02, 0.46, -W, 0.42, -1.45, YELLOW))
    # Light troughs across the top, and what holds them
    for z in (-1.0, 0.9):
        out += [b(4.4, 0.09, 0.34, 0, HIGH + 0.2, z, ENAMEL, r=0.01), b(4.3, 0.006, 0.27, 0, HIGH + 0.196, z, "#fff2d8 g1.2")]
        out += [tube([[x, 0, 0], [x, 0.6, 0]], 0.006, STEEL, 0, HIGH + 0.29, z, sides=6) for x in (-1.9, 1.9)]
    # Backing for the painting
    out += [s(2 * W, HIGH, 0.03, 0, 0, D - 0.015, TAN), s(0.03, HIGH, 2 * D, W - 0.015, 0, 0, TAN), b(2 * W, 0.05, 0.05, 0, HIGH, D - 0.03, OAK), b(0.05, 0.05, 2 * D, W - 0.03, HIGH, 0, OAK)]
    # Air: a duct in, with a quiet fan
    out += [lathe([[0, 0], [0.13, 0], [0.13, 0.78], [0, 0.78]], 2.5, HIGH + 0.1, -1.7, SOFT, sides=20), lathe([[0.13, 0.3], [0.145, 0.305], [0.145, 0.33], [0.13, 0.335]], 2.5, HIGH + 0.1, -1.7, ALUMINUM, sides=20)]
    return out


def ground():
    """Moss, a path of sand, a pond with stones around it, a log and some rocks."""
    import random
    dice = random.Random(9)
    out = [b(2 * W - 0.08, 0.014, 2 * D - 0.08, 0, 0.001, 0, "greenhouse_moss")]
    sand = [(-2.5, -0.03, 0.48), (-2.05, -0.1, 0.48), (-1.6, -0.22, 0.52), (-1.0, -0.3, 0.6), (-0.3, -0.32, 0.7), (0.4, -0.15, 0.6), (0.95, 0.2, 0.5), (1.35, 0.6, 0.42), (-2.35, -0.9, 0.45), (0.45, -0.95, 0.62)]
    out += [lathe([[r * 1.1, 0], [r, 0.006 + 0.0006 * i], [0, 0.007 + 0.0006 * i]], x, 0.012, z, "greenhouse_sand", sides=30) for i, (x, z, r) in enumerate(sand)]
    # Pond
    out += [lathe([[0.62, 0], [0.54, 0.016], [0.5, 0.0165], [0, 0.0165]], -0.35, 0.012, 1.4, "#18282b r0.03", sides=28)]
    for i in range(19):
        a = i / 19 * 2 * math.pi
        r = 0.57 + dice.uniform(-0.02, 0.03)
        q = dice.uniform(0.1, 0.19)
        out.append(sph(q * 1.2, q * 0.65, q, -0.35 + math.cos(a) * r, -0.01, 1.4 + math.sin(a) * r, dice.choice(["#7d7a70 r0.85", "#6a695f r0.9", "#8f897a r0.85"]), sides=9))
    for x, z, q in ((-0.55, 1.28, 0.16), (-0.2, 1.62, 0.2), (-0.12, 1.2, 0.11)):
        out.append(lathe([[q / 2, 0], [q / 2 - 0.004, 0.004], [0, 0.003]], x, 0.0285, z, "#4d7040 r0.5", sides=12))
    # Rocks
    for x, z, w, h, d in ((-1.78, 1.78, 0.62, 0.42, 0.5), (-1.5, 1.95, 0.36, 0.26, 0.34), (-2.05, 1.6, 0.3, 0.2, 0.3), (2.75, -0.35, 0.4, 0.3, 0.44), (2.8, -1.95, 0.46, 0.3, 0.34)):
        out.append(sph(w, h, d, x, -0.05, z, "greenhouse_sand" if w < 0.32 else "#77746a r0.9", sides=11))
    out.append(hit(0.62, 0.34, 0.5, -1.78, 0, 1.78))
    # Log
    out += [b(0.24, 1.15, 0.24, 1.0, -0.46, 1.93, "#5f4a35 r0.95", shape="lathe", points=[[0.09, 0], [0.12, 0.01], [0.112, 0.3], [0.118, 0.7], [0.105, 1.14], [0.09, 1.15]], sides=12, turn=[0, 12, 90]),
            cyl(0.18, 0.012, 0.45, 0.11, 2.05, "#b8935f r0.9", turn=[0, 12, 90])]
    return out


def tent():
    """A pup tent, half of a regulation pair, with a blanket. The mouth faces +Z."""
    w, h, d = 1.06, 0.86, 1.25
    slope = math.degrees(math.atan2(w / 2, h))
    side = math.hypot(w / 2, h)
    out = []
    for k in (-1, 1):
        out += [b(0.012, side, d, k * w / 4, h / 2 - side / 2, 0, CANVAS, turn=[0, 0, k * slope]),
                b(0.016, side * 0.99, 0.02, k * w / 4, h / 2 - side * 0.495, 0.02, "#5c5b40 r0.95", turn=[0, 0, k * slope]),
                b(0.03, side * 0.95, 0.16, k * (w / 4 + 0.04), h / 2 - side / 2 - 0.01, d / 2 + 0.05, "#77765a r0.95", turn=[0, k * -38, k * slope])] # Flaps tied back
        for z in (-d / 2, 0, d / 2):
            out += [cyl(0.014, 0.11, k * (w / 2 + 0.03), 0, z, OAK, turn=[0, 0, k * 18])]
    out += [prism([[-w / 2, 0], [w / 2, 0], [0, h]], 0.012, 0, 0, -d / 2, CANVAS), cyl(0.026, h + 0.1, 0, 0, d / 2 - 0.02, OAK), cyl(0.026, h + 0.1, 0, 0, -d / 2 + 0.02, OAK),
            tube([[0, h, -d / 2 - 0.05], [0, h + 0.004, 0], [0, h, d / 2 + 0.05]], 0.009, "#d8ceb0 r0.9")]
    for z in (-1, 1):
        out.append(tube([[0, h + 0.05, z * d / 2], [0, 0.02, z * (d / 2 + 0.36)]], 0.004, "#d8ceb0 r0.9", sides=5))
    # A blanket pushed into a nest, and a few things it is keeping
    out += [sph(0.95, 0.11, 1.0, 0, -0.03, -0.02, "#8a5648 r1.0", sides=16), b(0.9, 0.016, 1.06, 0, 0.004, 0, "#7a4c40 r1.0", r=0.007),
            b(0.86, 0.02, 0.05, 0, 0.004, 0.44, "#d9c79a r1.0", r=0.006), b(0.86, 0.02, 0.05, 0, 0.004, 0.36, "#d9c79a r1.0", r=0.006)]
    out += [sph(0.07, 0.07, 0.07, 0.33, 0.02, -0.4, "#e0b43a r0.5", sides=12), b(0.16, 0.006, 0.02, -0.33, 0.03, -0.35, "#e0b43a r0.5", turn=[0, 30, 0]), cyl(0.05, 0.05, -0.36, 0.02, -0.12, CHROME)]
    out += [hit(0.1, 0.5, d, -w / 2 + 0.02, 0, 0), hit(0.1, 0.5, d, w / 2 - 0.02, 0, 0), hit(w, h, 0.1, 0, 0, -d / 2)]
    return out


def microscope():
    x = "#1d1e1f r0.3"
    return [s(0.17, 0.025, 0.22, 0, 0, 0, x, r=0.01), b(0.05, 0.2, 0.05, 0, 0.02, -0.085, x, r=0.012), tube([[0, 0.12, -0.085], [0, 0.22, -0.1], [0, 0.29, -0.075], [0, 0.32, -0.02]], 0.02, x),
            b(0.13, 0.012, 0.13, 0, 0.143, 0, x, r=0.003), cyl(0.05, 0.03, 0, 0.1, 0, BRASS), cyl(0.06, 0.012, 0, 0.03, 0.01, CHROME, turn=[-35, 0, 0]),
            b(0.05, 0.17, 0.05, 0, 0.215, 0.045, BRASS, shape="lathe", points=[[0.015, 0], [0.019, 0.004], [0.019, 0.1], [0.022, 0.105], [0.022, 0.155], [0.017, 0.17]], sides=16, turn=[28, 0, 0]),
            cyl(0.046, 0.02, 0, 0.225, 0.0, x, turn=[28, 0, 0]), *[cyl(0.015, 0.04, q, 0.185, z_, BRASS, turn=[t, 0, r_]) for q, z_, t, r_ in ((0, 0.0, 0, 0), (0.02, -0.018, 0, 35), (-0.02, -0.018, 0, -35))],
            *[cyl(0.035, 0.018, k * 0.05, 0.17, -0.09, BRASS, turn=[0, 0, 90]) for k in (-1, 1)], *[cyl(0.022, 0.018, k * 0.045, 0.1, -0.09, BRASS, turn=[0, 0, 90]) for k in (-1, 1)],
            s(0.13, 0.012, 0.24, 0.2, 0, 0.03, OAK, r=0.003), hit(0.18, 0.36, 0.22, 0, 0, 0)]


BRASS = "#b8924a r0.3 m0.9"


def glove_box():
    """The front leans back: a frame of ivory steel, one sheet of glass and two ports."""
    out = [*cabinet(1.3, 0.62, 0.92, 0, 0, doors=3), s(1.24, 0.05, 0.66, 0, 0.93, -0.01, STEEL, r=0.008), b(1.16, 0.006, 0.58, 0, 0.982, -0.01, "#cfd2cc r0.3 m0.4")]
    out += [s(1.24, 0.85, 0.03, 0, 0.98, -0.325, IVORY), b(1.18, 0.8, 0.006, 0, 1.0, -0.306, "#dcd8c8 r0.7"), s(1.24, 0.035, 0.42, 0, 1.8, -0.13, IVORY, r=0.01)]
    side = [[-0.34, 0], [0.33, 0], [0.33, 0.4], [0.08, 0.84], [-0.34, 0.84]]
    for k in (-1, 1): # Each end
        out.append({**prism([[-p[0] if k > 0 else p[0], p[1]] for p in side], 0.03, k * 0.605, 0.98, 0, IVORY, turn=[0, 90 if k > 0 else -90, 0])})
        out.append(hit(0.05, 0.84, 0.66, k * 0.605, 0.98, 0))
    out += [b(1.24, 0.42, 0.03, 0, 0.98, 0.32, IVORY, r=0.006)]
    for k in (-1, 1): # Ports with their clamping rings
        out += [b(0.26, 0.03, 0.26, k * 0.27, 1.175, 0.345, ALUMINUM, shape="lathe", points=[[0.085, 0], [0.13, 0], [0.13, 0.02], [0.118, 0.03], [0.085, 0.03]], sides=28, turn=[90, 0, 0]),
                cyl(0.172, 0.006, k * 0.27, 1.187, 0.338, RUBBER, turn=[90, 0, 0])]
        out += [cyl(0.014, 0.012, k * 0.27 + math.cos(a) * 0.112, 1.184 + math.sin(a) * 0.112, 0.362, STEEL, turn=[90, 0, 0]) for a in (0.4, 1.5, 2.6, 3.7, 4.8, 5.8)]
    lean = math.degrees(math.atan2(0.25, 0.44))
    long = math.hypot(0.25, 0.44)
    out += [b(1.16, long, 0.008, 0, 1.6 - long / 2, 0.205, GLASS, turn=[-lean, 0, 0])]
    for y, z in ((1.385, 0.335), (1.8, 0.09)):
        out.append(b(1.24, 0.04, 0.03, 0, y, z, ALUMINUM, r=0.006, turn=[-lean, 0, 0]))
    for x in (-0.6, 0.6):
        out.append(b(0.045, long, 0.022, x, 1.6 - long / 2, 0.21, ALUMINUM, r=0.005, turn=[-lean, 0, 0]))
    out += [b(1.0, 0.012, 0.1, 0, 1.786, -0.13, "#f4f2e4 g1.3")]
    out += [tube([[0.5, 0, 0], [0.5, 0.4, 0], [0.5, 0.75, -0.12], [0.5, 1.2, -0.13]], 0.035, SOFT, 0, 1.83, -0.16, sides=12), cyl(0.12, 0.05, 0.5, 1.83, -0.16, ALUMINUM)]
    out += [cyl(0.09, 0.03, -0.45, 1.83, -0.1, STEEL), b(0.09, 0.03, 0.09, -0.45, 1.88, -0.1, IVORY, r=0.006)]
    # Beside the object: a cushion, a small balance pan and a ruler
    out += [b(0.2, 0.024, 0.2, 0, 0.988, -0.04, "#3f4a54 r1.0", r=0.01), b(0.3, 0.003, 0.028, 0.32, 0.989, 0.09, "#e0c98a r0.6", turn=[0, 12, 0]), cyl(0.07, 0.03, -0.4, 0.988, -0.14, CHROME)]
    out += [b(1.26, 0.03, 0.02, 0, 0.955, 0.335, MAGENTA), b(1.26, 0.012, 0.021, 0, 0.94, 0.335, YELLOW)]
    return out


def light_box():
    out = [b(1.46, 0.66, 0.08, 0, 1.19, 0.06, IVORY, r=0.012), b(1.36, 0.57, 0.006, 0, 1.235, 0.1, DARK), b(1.46, 0.02, 0.1, 0, 1.845, 0.06, ALUMINUM, r=0.004)]
    out += [b(0.09, 0.12, 0.06, 0.74 + 0.0, 1.34, 0.04, STEEL, r=0.006), b(0.02, 0.035, 0.02, 0.74, 1.39, 0.075, BAKELITE, turn=[-20, 0, 0]), tube([[0.74, 0, 0], [0.74, 0.9, 0]], 0.011, ALUMINUM, 0, 1.46, 0.02)]
    # The rack under it
    out += [s(1.34, 0.03, 0.16, 0, 0.72, 0.12, SAND, r=0.006), s(1.34, 0.18, 0.02, 0, 0.72, 0.03, SAND, r=0.004), b(1.34, 0.09, 0.012, 0, 0.72, 0.195, SAND, r=0.004)]
    out += [b(0.006, 0.12, 0.15, -0.6 + i * 0.15, 0.74, 0.12, ALUMINUM) for i in range(9)]
    out += [b(0.03, 0.72, 0.03, x, 0, 0.05, STEEL) for x in (-0.62, 0.62)]
    return out


def tanks():
    out = [*cabinet(1.9, 0.42, 0.9, 0, 0, doors=4)]
    for i in range(3):
        x = (i - 1) * 0.6
        out += [s(0.54, 0.4, 0.4, x, 0.98, 0, "#33443f r0.4"), b(0.56, 0.03, 0.42, x, 0.965, 0, STEEL, r=0.004), b(0.56, 0.026, 0.42, x, 1.372, 0, STEEL, r=0.004)]
        out += [b(0.022, 0.4, 0.024, x + k * 0.268, 0.98, 0.196, STEEL) for k in (-1, 1)]
        out += [b(0.5, 0.05, 0.16, x, 1.398, 0.05, ENAMEL, r=0.01), b(0.44, 0.004, 0.1, x, 1.396, 0.05, "#fff2d8 g1")]
    out += [b(0.16, 0.09, 0.12, -0.84, 1.42, -0.1, "#5d6a4c r0.5", r=0.01), tube([[-0.84, 0.0, 0], [-0.84, 0.1, 0], [-0.7, 0.14, 0], [-0.62, 0.06, 0.02], [-0.62, -0.1, 0.02]], 0.005, "#d8d0ba r0.5", 0, 1.48, -0.1, sides=6)]
    return out


def incubator():
    return [s(0.72, 0.8, 0.56, 0, 0, 0, SAND, r=0.012), b(0.66, 0.7, 0.012, 0, 0.05, 0.28, IVORY, r=0.006), *pull(0.24, 0.62, 0.286),
            b(0.74, 0.04, 0.58, 0, 0.8, 0, ALUMINUM, r=0.006), s(0.72, 0.62, 0.03, 0, 0.84, -0.255, IVORY), s(0.03, 0.62, 0.52, -0.345, 0.84, -0.005, IVORY), s(0.03, 0.62, 0.52, 0.345, 0.84, -0.005, IVORY), s(0.72, 0.03, 0.54, 0, 1.46, 0, IVORY, r=0.01),
            b(0.72, 0.09, 0.03, 0, 1.37, 0.245, IVORY, r=0.004), b(0.72, 0.07, 0.03, 0, 0.84, 0.245, IVORY, r=0.004), b(0.64, 0.01, 0.46, 0, 0.845, 0, "#d8cfb4 r0.8"), b(0.64, 0.5, 0.006, 0, 0.86, -0.238, "#e6e0ce r0.7"),
            hit(0.62, 0.42, 0.04, 0, 0.9, 0.2), cyl(0.09, 0.012, -0.2, 1.41, 0.262, ALUMINUM, turn=[90, 0, 0]), cyl(0.074, 0.004, -0.2, 1.414, 0.268, PAPER, turn=[90, 0, 0]), b(0.003, 0.03, 0.003, -0.193, 1.42, 0.272, "#b8452f r0.5", turn=[0, 0, -25]),
            cyl(0.016, 0.01, 0.1, 1.41, 0.262, AMBER, turn=[90, 0, 0]), cyl(0.03, 0.02, 0.22, 1.405, 0.266, BAKELITE, turn=[90, 0, 0]), cyl(0.07, 0.05, 0.2, 1.49, -0.08, STEEL), cyl(0.07, 0.05, -0.2, 1.49, -0.08, STEEL)]


def scale():
    out = [s(0.42, 0.075, 0.6, 0, 0, 0.36, "#d8d3c2 r0.4", r=0.015), b(0.36, 0.008, 0.36, 0, 0.075, 0.44, RUBBER, r=0.003), *[b(0.34, 0.004, 0.008, 0, 0.083, 0.3 + i * 0.03, "#2c2c2d r0.9") for i in range(10)]]
    out += [s(0.09, 1.36, 0.06, 0, 0.07, 0.11, "#d8d3c2 r0.4", r=0.012), b(0.02, 0.9, 0.012, 0, 1.38, 0.13, ALUMINUM), b(0.13, 0.05, 0.05, 0, 1.4, 0.13, "#d8d3c2 r0.4", r=0.01)]
    out += [b(0.03, 0.09, 0.03, k * 0.245, 1.41, 0.17, ALUMINUM, r=0.004) for k in (-1, 1)] + [b(0.52, 0.02, 0.02, 0, 1.36, 0.16, ALUMINUM, r=0.004)]
    out += [b(0.34, 2.36, 0.012, -0.44, 0.35, 0.024, "#e9e2cb r0.85", r=0.003), b(0.36, 0.03, 0.02, -0.44, 2.7, 0.026, OAK, r=0.004), b(0.36, 0.03, 0.02, -0.44, 0.33, 0.026, OAK, r=0.004)]
    out += screws([(-0.44 + k * 0.15, y) for k in (-1, 1) for y in (0.42, 2.66)], 0.032)
    return out


def shower():
    y = YELLOW
    out = [tube([[0.12, 0, 0.06], [0.12, 2.3, 0.06], [0.1, 2.36, 0.1], [0.02, 2.37, 0.3], [0, 2.36, 0.47], [0, 2.32, 0.5], [0, 2.24, 0.5]], 0.018, y, sides=10),
           lathe([[0, 0], [0.115, 0], [0.11, 0.012], [0.035, 0.06], [0.02, 0.09]], 0, 2.18, 0.5, y, sides=24), cyl(0.2, 0.003, 0, 2.178, 0.5, "#8b8f90 r0.4 m0.7"),
           b(0.14, 0.02, 0.02, 0.2, 2.19, 0.42, y), cyl(0.05, 0.05, 0.12, 2.17, 0.06, ALUMINUM)]
    out += [lathe([[0.02, 0], [0.06, 0.005], [0.15, 0.05], [0.17, 0.1], [0.166, 0.104], [0.145, 0.06], [0.05, 0.02], [0, 0.018]], 0, 0.9, 0.22, y, sides=26), tube([[0, 0, 0], [0, 0.05, 0]], 0.02, y, 0, 0.86, 0.22), tube([[0, 0.87, 0.22], [0, 0.6, 0.2], [0, 0.55, 0.06], [0.12, 0.55, 0.06]], 0.018, y)]
    out += [tube([[k * 0.075, 0, 0.0], [k * 0.075, 0.13, 0.0]], 0.009, CHROME, 0, 0.92, 0.24) for k in (-1, 1)] + [cyl(0.034, 0.02, k * 0.075, 1.04, 0.24, "#3f7a4c r0.5") for k in (-1, 1)]
    out += [b(0.8, 0.006, 0.8, 0, 0.001, 0.5, "#9a9c94 r0.5"), *[b(0.7, 0.004, 0.012, 0, 0.006, 0.2 + i * 0.05, "#6b6d68 r0.5 m0.4") for i in range(13)], hit(0.3, 0.3, 0.3, 0, 0.75, 0.2)]
    out += [b(0.3, 0.2, 0.006, -0.32, 1.65, 0.034, "#3f7a4c r0.6", r=0.002)]
    return out


def island():
    """The bench in the middle: shelves of glassware over it, gas taps, and room to work on both sides."""
    out = [*cabinet(3.0, 0.8, 0.92, doors=5, drawers=1)]
    face = -0.4
    for i in range(5):
        px = -1.2 + i * 0.6
        out += [b(0.57, 0.68, 0.014, px, 0.11, face, SAND, r=0.005), b(0.11, 0.011, 0.011, px, 0.72, face - 0.03, CHROME), *[b(0.011, 0.011, 0.024, px + k * 0.05, 0.72, face - 0.017, CHROME) for k in (-1, 1)]]
    out += [b(2.2, 0.025, 0.2, 0.25, 1.32, -0.12, OAK, r=0.004), b(2.2, 0.025, 0.2, 0.25, 1.62, -0.12, OAK, r=0.004)] + [b(0.03, 0.75, 0.2, x, 0.92, -0.12, ALUMINUM) for x in (-0.84, 0.25, 1.34)]
    colors = ["#b98a3a r0.1", "#5f8f8a r0.1", "#7a4a34 r0.1", "#c9d3cf r0.08", "#8a9a4c r0.1", "#3f5f7a r0.1"]
    for i in range(9): # Reagent bottles
        x = -0.7 + i * 0.105
        out += [lathe([[0, 0], [0.036, 0], [0.038, 0.004], [0.038, 0.095], [0.016, 0.12], [0.016, 0.145]], x, 1.345, -0.12, colors[i % 6], sides=14), lathe([[0, 0], [0.013, 0], [0.013, 0.012], [0.021, 0.018], [0.021, 0.028], [0, 0.03]], x, 1.488, -0.12, "#dfe5e2 r0.1", sides=12), b(0.044, 0.04, 0.002, x, 1.375, -0.081, PAPER)]
    for i, r in enumerate((0.055, 0.042, 0.062, 0.036, 0.05)):
        out += flask(0.42 + i * 0.19, 1.345, -0.12, r, GLASS, colors[(i * 2 + 1) % 6])
    for i in range(8): # Books and boxes on top
        h = 0.19 + 0.03 * ((i * 7) % 3)
        out.append(b(0.045, h, 0.15, -0.7 + i * 0.052, 1.645, -0.12, ["#5b3a2c r0.8", "#31506b r0.8", "#6d6c4c r0.8", "#8a3b2a r0.8"][i % 4], r=0.004))
    out += [b(0.3, 0.14, 0.18, x, 1.645, -0.12, m, r=0.004) for x, m in ((0.05, TAN), (0.5, SOFT), (0.95, "#a99a78 r0.85"))]
    out += [b(0.16, 0.05, 0.002, x, 1.69, -0.028, PAPER) for x in (0.05, 0.5, 0.95)]
    # A rack of tubes, a tripod, a beaker of pencils
    out += [b(0.3, 0.012, 0.07, 0.75, 1.0, 0.12, OAK), b(0.3, 0.012, 0.07, 0.75, 0.93, 0.12, OAK), *[b(0.012, 0.1, 0.07, x, 0.92, 0.12, OAK) for x in (0.6, 0.9)]]
    out += [lathe([[0, 0], [0.007, 0.003], [0.009, 0.01], [0.009, 0.12], [0.0105, 0.122]], 0.64 + i * 0.037, 0.945, 0.12, colors[(i * 5 + 2) % 6], sides=10) for i in range(7)]
    out += [lathe([[0, 0], [0.035, 0], [0.036, 0.003], [0.036, 0.09], [0.038, 0.092]], -0.35, 0.92, 0.2, "#cfd9d6 r0.1", sides=16)] + [cyl(0.007, 0.16, -0.35 + dx, 0.93, 0.2 + dz, "#e0b43a r0.5", turn=[t, 0, r_]) for dx, dz, t, r_ in ((0.01, 0, 8, 6), (-0.012, 0.01, -9, 5), (0, -0.014, 4, -10))]
    return out


def lab_stool():
    return prop([cyl(0.36, 0.05, 0, 0.62, 0, "#4a4e44 r0.6"), cyl(0.37, 0.012, 0, 0.612, 0, CHROME), cyl(0.05, 0.56, 0, 0.06, 0, CHROME), lathe([[0, 0], [0.23, 0], [0.235, 0.01], [0.2, 0.025], [0.04, 0.05], [0, 0.06]], 0, 0, 0, STEEL, solid=True),
                 b(0.32, 0.02, 0.32, 0, 0.24, 0, CHROME, shape="lathe", points=[[0.14, 0], [0.155, 0.002], [0.155, 0.018], [0.14, 0.02]], sides=22), tube([[-0.15, 0, 0], [0.15, 0, 0]], 0.007, CHROME, 0, 0.25, 0), tube([[0, 0, -0.15], [0, 0, 0.15]], 0.007, CHROME, 0, 0.25, 0), hit(0.26, 0.6, 0.26, 0, 0, 0)],
                seats=[{"at": [0, 0.67, 0], "size": [0.4, 0.7, 0.4], "yaw": 180}])


def easy_chair():
    f = "#8a6a4a r0.95"
    return prop([s(0.66, 0.16, 0.62, 0, 0.22, 0.02, f, r=0.05), b(0.56, 0.13, 0.56, 0, 0.34, 0.06, "#96754f r0.95", r=0.05), s(0.66, 0.62, 0.16, 0, 0.32, -0.28, f, r=0.06, turn=[-10, 0, 0]), b(0.5, 0.48, 0.1, 0, 0.44, -0.2, "#96754f r0.95", r=0.045, turn=[-10, 0, 0]),
                 *[s(0.1, 0.05, 0.6, k * 0.36, 0.56, 0.02, OAK, r=0.02) for k in (-1, 1)], *[b(0.04, 0.58, 0.045, k * 0.36, 0, z, OAK, r=0.01) for k in (-1, 1) for z in (-0.24, 0.27)],
                 b(0.46, 0.645, 0.2, 0.02, 0.315, -0.28, "#a39ab0 r1.0", r=0.07, turn=[-10, 0, 0]), *[b(0.465, 0.04, 0.204, 0.02, 0.315 + q, -0.28 - q * 0.1, "#d9d0b8 r1.0", r=0.02, turn=[-10, 0, 0]) for q in (0.1, 0.17)]],
                seats=[{"at": [0, 0.47, 0.06], "size": [0.6, 0.95, 0.6]}])


def desk():
    out = [s(1.6, 0.04, 0.72, 0, 0.72, 0, LINO, r=0.012), b(1.605, 0.01, 0.725, 0, 0.716, 0, ALUMINUM), s(0.44, 0.63, 0.62, 0.52, 0.08, 0, IVORY, r=0.01), b(0.4, 0.08, 0.56, 0.52, 0, 0, DARK), s(0.04, 0.72, 0.62, -0.76, 0, 0, IVORY, r=0.008), b(1.1, 0.4, 0.02, -0.22, 0.32, -0.28, IVORY), b(0.85, 0.09, 0.02, -0.22, 0.62, 0.3, SAND, r=0.004)]
    out += [b(0.52, 0.006, 0.36, -0.08, 0.76, 0.12, "#4f6a58 r0.9", r=0.002)] # Blotter
    out += [b(0.3, 0.015, 0.22, 0.3, 0.76, 0.18, OAK, r=0.004), b(0.29, 0.03, 0.21, 0.3, 0.775, 0.18, PAPER)] # Papers
    # A photograph, a jar of buttons and a mug
    out += [b(0.16, 0.2, 0.012, -0.22, 0.77, -0.25, OAK, r=0.004, turn=[-12, 0, 0]), b(0.13, 0.165, 0.004, -0.22, 0.788, -0.242, "#a9a08a r0.6", turn=[-12, 0, 0]), b(0.07, 0.08, 0.004, -0.22, 0.79, -0.238, "#5c5566 r0.7", turn=[-12, 0, 0], shape="sphere"), *[b(0.008, 0.05, 0.003, -0.22 + k * 0.02, 0.86, -0.255, "#5c5566 r0.7", turn=[-12, 0, k * -14]) for k in (-1, 1)]]
    out += [lathe([[0, 0], [0.038, 0], [0.04, 0.005], [0.04, 0.09], [0.043, 0.094], [0.036, 0.092], [0.034, 0.01], [0, 0.008]], 0.1, 0.76, -0.2, "#31506b r0.3", sides=18), tube([[0.04, 0.02, 0], [0.068, 0.03, 0], [0.068, 0.065, 0], [0.04, 0.075, 0]], 0.006, "#31506b r0.3", 0.1, 0.76, -0.2)]
    return out


def desk_chair():
    f = "#5d6a4c r0.9"
    return prop([s(0.46, 0.07, 0.44, 0, 0.42, 0, f, r=0.03), b(0.42, 0.34, 0.05, 0, 0.6, -0.21, f, r=0.022, turn=[-8, 0, 0]), b(0.05, 0.3, 0.02, 0, 0.42, -0.235, STEEL), cyl(0.05, 0.36, 0, 0.08, 0, STEEL), *[b(0.05, 0.035, 0.28, math.sin(a) * 0.13, 0.05, math.cos(a) * 0.13, STEEL, r=0.012, turn=[0, math.degrees(a), 0]) for a in (0, 1.257, 2.513, 3.77, 5.027)],
                 *[sph(0.05, 0.05, 0.05, math.sin(a) * 0.26, 0, math.cos(a) * 0.26, RUBBER, sides=10) for a in (0, 1.257, 2.513, 3.77, 5.027)], hit(0.4, 0.42, 0.4, 0, 0, 0)], seats=[{"at": [0, 0.49, 0], "size": [0.5, 0.9, 0.5]}])


def bookcase():
    """Binders, box files, a radio nobody turns on, and a fern in a jar of its own."""
    import random
    dice = random.Random(4)
    out = [s(1.2, 1.75, 0.02, 0, 0, -0.15, SAND), *[s(0.025, 1.75, 0.32, x, 0, 0, IVORY, r=0.004) for x in (-0.6, 0.6)], *[s(1.18, 0.022, 0.31, 0, y, 0, IVORY, r=0.004) for y in (0.08, 0.5, 0.92, 1.34, 1.728)]]
    spines = ["#5b3a2c r0.8", "#31506b r0.8", "#6d6c4c r0.8", "#8a3b2a r0.8", "#b9ad8a r0.85", "#3b3f3a r0.8"]
    for y in (0.102, 0.522, 0.942, 1.362):
        x = -0.56
        while x < 0.5:
            w = dice.choice([0.035, 0.05, 0.07, 0.075])
            if dice.random() < 0.1:
                x += 0.12
                continue
            h = dice.uniform(0.24, 0.33)
            m = dice.choice(spines)
            out.append(b(w - 0.003, h, 0.22, x + w / 2, y, -0.01, m, r=0.004))
            if w > 0.06:
                out += [b(w - 0.025, 0.07, 0.002, x + w / 2, y + h * 0.55, 0.101, PAPER), cyl(0.016, 0.002, x + w / 2, y + 0.05, 0.101, CHROME, turn=[90, 0, 0])]
            x += w
    out += [b(0.34, 0.2, 0.2, -0.36, 1.75, 0, TAN, r=0.01), b(0.16, 0.06, 0.002, -0.36, 1.82, 0.101, PAPER), b(0.3, 0.16, 0.2, -0.36, 1.95, 0, SOFT, r=0.01)]
    out += [lathe([[0, 0], [0.09, 0], [0.13, 0.14], [0.14, 0.145], [0.14, 0.17], [0.125, 0.172], [0.12, 0.15], [0, 0.15]], 0.3, 1.75, 0, "#7f98a0 r0.4", sides=20)]
    return out


def hooks():
    """A rail with two lab coats and a yellow raincoat, for wet days."""
    out = [b(1.1, 0.09, 0.022, 0, 0.72, 0.011, OAK, r=0.005)]
    for i in range(4):
        x = -0.42 + i * 0.28
        out += [tube([[x, 0.76, 0.02], [x, 0.745, 0.07], [x, 0.77, 0.085]], 0.006, BRASS), ]
    for x, m, dark, long in ((-0.42, "#efece2 r0.95", "#d8d4c6 r0.95", 0.86), (-0.14, "#e9e6da r0.95", "#d2cebf r0.95", 0.82), (0.14, "#e8b820 r0.45", "#c99a12 r0.5", 0.74)):
        top = 0.76
        out += [b(0.24, long, 0.09, x, top - long, 0.075, m, shape="prism", points=[[-0.12, 0], [0.12, 0], [0.085, long - 0.05], [0.03, long], [-0.03, long], [-0.085, long - 0.05]]),
                b(0.052, long * 0.72, 0.055, x - 0.105, top - long * 0.8, 0.09, dark, r=0.024, turn=[0, 0, -4]), b(0.052, long * 0.72, 0.055, x + 0.105, top - long * 0.8, 0.09, dark, r=0.024, turn=[0, 0, 4]),
                b(0.004, long * 0.8, 0.003, x, top - long, 0.121, dark), *[cyl(0.011, 0.004, x + 0.014, top - 0.2 - q * 0.12, 0.122, dark, turn=[90, 0, 0]) for q in range(3)], b(0.075, 0.07, 0.006, x + 0.05, top - long * 0.72, 0.121, dark)]
    out += [b(0.03, 0.11, 0.004, -0.36, 0.48, 0.123, "#31506b r0.6")] # A pen
    return out


def drawings():
    """Pictures by Specimen 9, pinned along a string. It paints by leaning on the paper."""
    import random
    dice = random.Random(22)
    out = [tube([[-1.15, 0.36, 0.02], [-0.5, 0.31, 0.02], [0.2, 0.3, 0.02], [1.15, 0.36, 0.02]], 0.003, "#d8ceb0 r0.9", sides=5)]
    paint = ["#8f7ac0 r0.8", "#e0b43a r0.8", "#5f8fb0 r0.8", "#c0607a r0.8", "#6f9a58 r0.8"]
    for i in range(5):
        x, lean = -0.88 + i * 0.44, dice.uniform(-4, 4)
        out += [b(0.34, 0.26, 0.002, x, 0.06, 0.018, "#f0ebdc r0.9", turn=[0, 0, lean]), b(0.012, 0.05, 0.012, x - 0.1, 0.29, 0.024, "#c69a62 r0.8"), b(0.012, 0.05, 0.012, x + 0.1, 0.29, 0.024, "#c69a62 r0.8")]
        dab = lambda px, py, w, h, m: b(w, h, 0.004, x + px, 0.19 + py - h / 2, 0.0195, m, shape="sphere", sides=10)
        if i == 0: # Itself
            out += [dab(0, -0.02, 0.13, 0.17, paint[0]), dab(-0.03, 0.02, 0.022, 0.03, DARK), dab(0.03, 0.02, 0.022, 0.03, DARK)]
        elif i == 1: # The lamp
            out += [dab(0.02, 0.02, 0.12, 0.12, paint[1])] + [dab(0.02 + math.cos(a) * 0.09, 0.02 + math.sin(a) * 0.085, 0.025, 0.025, paint[1]) for a in (0.2, 1.2, 2.3, 3.4, 4.4, 5.5)]
        elif i == 2: # The lake
            out += [dab(0, -0.06, 0.28, 0.07, paint[2]), dab(-0.07, 0.03, 0.12, 0.08, paint[4]), dab(0.06, 0.04, 0.13, 0.1, paint[4]), dab(0.03, -0.05, 0.05, 0.016, paint[3])]
        elif i == 3: # Two of it, one much taller
            out += [dab(-0.06, -0.04, 0.09, 0.12, paint[0]), dab(0.07, -0.005, 0.07, 0.2, paint[2]), dab(0.005, -0.03, 0.05, 0.016, paint[3])]
        else: # The yellow one again
            out += [dab(dice.uniform(-0.12, 0.12), dice.uniform(-0.08, 0.08), 0.04, 0.03, paint[1]) for _ in range(9)]
    return out


def fern(x, z, yaw, size, part):
    """One fern of the four in the model, which stand 1 m apart there, set down at x, z."""
    away, a = {"fern_02_a": (0, 1), "fern_02_b": (0, 0), "fern_02_c": (1, 0), "fern_02_d": (1, 1)}[part], math.radians(yaw)
    return model("fern_02", x - size * (away[0] * math.cos(a) + away[1] * math.sin(a)), 0, z - size * (away[1] * math.cos(a) - away[0] * math.sin(a)), yaw, scale=size, only=[part])


def pipes():
    """Ducts and pipes under the laboratory's ceiling, hung on rods. Its origin is the middle of the room."""
    duct = "#b9b3a0 r0.6"
    out = [b(10.6, 0.26, 0.4, 0, 2.94, -3.3, duct, r=0.01)]
    out += [b(0.03, 0.29, 0.43, -5 + i * 1.25, 2.925, -3.3, "#a39d8a r0.6") for i in range(9)]
    for x in (-3.4, 0.6, 4.2): # Grilles
        out += [b(0.6, 0.012, 0.24, x, 2.93, -3.3, ALUMINUM)] + [b(0.54, 0.008, 0.012, x, 2.924, -3.39 + i * 0.045, DARK) for i in range(5)]
    for z, m, q in ((-2.93, "#8a4a3a r0.6", 0.028), (-2.83, "#4f7a6a r0.6", 0.022), (-2.75, "#c9c4b2 r0.6", 0.016)):
        out.append(tube([[-5.35, 3.06, z], [5.3, 3.06, z]], q, m, sides=8))
    out += [b(0.03, 0.04, 0.28, -4.4 + i * 2.2, 3.085, -2.84, STEEL) for i in range(5)]
    return out


PROPS = {
    # Next door: the habitat
    "lab_life_habitat": prop(glass_wall() + ground(), script=S_ + "life_front",
        models=[fern(x, z, yaw, q, part) for x, z, yaw, q, part in ((-2.75, 1.95, 20, 1.1, "fern_02_a"), (2.75, 0.1, 140, 0.95, "fern_02_a"), (-0.95, 2.0, 75, 0.8, "fern_02_d"), (0.35, 1.9, 210, 0.75, "fern_02_a"), (2.35, -1.95, 300, 0.85, "fern_02_a"), (-1.05, -1.95, 45, 0.6, "fern_02_d"))]),
    "lab_life_tent": prop(tent()),
    "lab_life_nine": prop([], script=S_ + "life_nine"),
    "lab_life_ball": prop([], script=S_ + "life_ball"),
    "lab_life_hatch": prop([s(0.4, 0.09, 0.34, 0, 0, 0.27, ENAMEL, r=0.012), b(0.4, 0.02, 0.06, 0, 0.09, 0.41, YELLOW, r=0.004), b(0.025, 0.02, 0.8, -0.13, 0.092, -0.1, STEEL), b(0.025, 0.02, 0.8, 0.13, 0.092, -0.1, STEEL),
        s(0.34, 0.08, 0.36, 0, 0, -0.43, ENAMEL, r=0.012), b(0.3, 0.11, 0.008, 0, 0.55, 0.045, ALUMINUM, r=0.002)], script=S_ + "life_hatch"),
    "lab_life_sun": prop([lathe([[0, 0], [0.19, 0], [0.2, 0.012], [0.17, 0.03], [0.03, 0.045], [0, 0.046]], 0, 0.01, 0, STEEL, solid=True), cyl(0.032, 1.62, 0, 0.04, 0, CHROME), cyl(0.046, 0.06, 0, 1.0, 0, BAKELITE), cyl(0.05, 0.08, 0, 1.62, 0, BAKELITE), tube([[0.02, 0.03, -0.02], [0.05, 0.012, -0.2], [0.02, 0.012, -0.34]], 0.005, RUBBER)], script=S_ + "life_sun"),
    "lab_life_mirror": prop([b(0.62, 0.98, 0.022, 0, 0.13, 0.006, OAK, r=0.008), b(0.05, 0.13, 0.3, -0.2, 0, -0.02, OAK, r=0.01), b(0.05, 0.13, 0.3, 0.2, 0, -0.02, OAK, r=0.01), b(0.04, 0.9, 0.03, 0, 0.05, -0.12, OAK, turn=[12, 0, 0]), hit(0.62, 1.1, 0.1, 0, 0, 0)], script=S_ + "life_mirror"),
    "lab_life_chimes": prop([*[tube([[k * 0.33, 0, -0.16], [k * 0.33, 0.42, 0], [k * 0.33, 0, 0.16]], 0.012, OAK) for k in (-1, 1)], *[b(0.03, 0.42, 0.03, k * 0.33, 0.42, 0, OAK, r=0.006) for k in (-1, 1)], tube([[-0.33, 0.36, 0], [0.33, 0.36, 0]], 0.012, OAK),
        *[prism([[-0.33, 0], [0.33, 0], [0.33, 0.025], [-0.33, 0.025]], 0.022, 0, 0.827, k * 0.085, OAK) for k in (-1, 1)], b(0.72, 0.03, 0.2, 0, 0.8, 0, OAK, r=0.006), *[b(0.02, 0.05, 0.36, k * 0.34, 0.81, 0, OAK, r=0.005) for k in (-1, 1)], b(0.68, 0.045, 0.012, 0, 0.805, 0.172, SOFT, r=0.003), hit(0.7, 0.8, 0.24, 0, 0, 0)], script=S_ + "life_chimes"),
    "lab_life_pantry": prop([s(1.5, 1.86, 0.03, 0, 0, -0.18, SAND), *[s(0.03, 1.86, 0.4, k * 0.735, 0, 0.0, IVORY, r=0.006) for k in (-1, 1)], *[s(1.46, 0.024, 0.38, 0, y, 0.0, IVORY, r=0.005) for y in (0.08, 0.62, 1.036, 1.436, 1.836)], *[b(1.46, 0.03, 0.006, 0, y - 0.003, 0.193, SAND) for y in (0.62, 1.036, 1.436)],
        # Below, what comes in bulk
        *[b(0.34, 0.3, 0.3, x, 0.104, 0.0, m, r=0.01) for x, m in ((-0.5, OAK), (-0.12, "#c8b48a r0.95"))], *[b(0.3, 0.008, 0.304, -0.5, y, 0.0, "#6d4d30 r0.8") for y in (0.18, 0.28)], sph(0.36, 0.34, 0.28, 0.36, 0.1, 0, "#d2c39c r1.0"), b(0.07, 0.07, 0.07, 0.36, 0.42, 0, "#d2c39c r1.0", r=0.02),
        b(0.5, 0.11, 0.006, 0, 1.87, 0.17, ALUMINUM, r=0.002)], script=S_ + "life_pantry"),
    "lab_life_stove": prop([*cabinet(2.0, 0.6, 0.9, doors=4, drawers=1), b(2.0, 0.09, 0.02, 0, 0.9, -0.3, IVORY, r=0.005), b(0.36, 0.02, 0.26, 0.15, 0.9, 0.08, OAK, r=0.006), b(0.012, 0.018, 0.24, 0.24, 0.92, 0.08, CHROME, turn=[0, 20, 0]), tube([[0.36, 0.92, -0.16], [0.36, 1.12, -0.16]], 0.05, SOFT, sides=16),
        *[tube([[0.36 + dx, 1.1, -0.16 + dz], [0.36 + dx * 2.4, 1.27, -0.16 + dz * 2]], 0.006, m) for dx, dz, m in ((0.012, 0.01, OAK), (-0.014, 0.004, CHROME), (0.002, -0.014, OAK))]], script=S_ + "life_stove"),
    "lab_life_record": prop([b(1.56, 0.86, 0.02, 0, -0.43, 0.008, OAK, r=0.006), b(1.48, 0.78, 0.004, 0, -0.39, 0.018, "#2d3a34 r0.95"), b(1.56, 0.02, 0.07, 0, -0.445, 0.04, OAK, r=0.005), *[cyl(0.01, 0.07, x, -0.42, 0.05, "#efeee8 r0.9", turn=[0, 0, 90]) for x in (-0.3, 0.2)], b(0.13, 0.04, 0.045, 0.5, -0.425, 0.05, "#5a4a3a r0.95", r=0.008)], script=S_ + "life_record"),
    "lab_life_tape": prop([s(0.6, 0.03, 0.44, 0, 0.86, 0, SAND, r=0.008), s(0.6, 0.03, 0.44, 0, 0.24, 0, SAND, r=0.008), *[b(0.025, 0.84, 0.025, x, 0.04, z, CHROME) for x in (-0.28, 0.28) for z in (-0.2, 0.2)], *[sph(0.05, 0.05, 0.05, x, 0, z, RUBBER, sides=10) for x in (-0.28, 0.28) for z in (-0.2, 0.2)],
        b(0.46, 0.07, 0.36, 0, 0.89, 0, "#5d6a4c r0.55", r=0.012), b(0.44, 0.01, 0.34, 0, 0.957, 0, "#c9c6ba r0.4", r=0.003), b(0.12, 0.02, 0.05, 0, 0.967, 0.09, DARK, r=0.005), *[b(0.022, 0.014, 0.03, -0.17 + i * 0.03, 0.967, 0.13, IVORY, r=0.003) for i in range(4)], cyl(0.03, 0.012, 0.17, 0.967, 0.13, BAKELITE), tube([[-0.19, 0.977, -0.02], [-0.06, 0.977, 0.09], [0.06, 0.977, 0.09], [0.19, 0.977, -0.02]], 0.0014, "#4a3428 r0.4", sides=4),
        *[b(0.19, 0.19, 0.02, -0.18 + i * 0.03, 0.28, 0.02, m, r=0.003) for i, m in enumerate(("#8a3b2a r0.8", TAN, "#31506b r0.8", TAN, "#6d6c4c r0.8"))]], script=S_ + "life_tape"),
    "lab_life_drawers": prop([s(1.32, 0.04, 0.46, 0, 1.1, 0, OAK, r=0.008), s(1.3, 1.0, 0.02, 0, 0.1, -0.2, SAND), b(1.3, 0.1, 0.4, 0, 0, -0.02, DARK), *[s(0.022, 1.0, 0.42, x, 0.1, 0, SAND) for x in (-0.639, -0.21, 0.21, 0.639)], *[b(1.28, 0.014, 0.4, 0, 0.98 - 0.105 - i * 0.21 - 0.003, 0, SAND) for i in range(4)], b(1.3, 0.12, 0.42, 0, 0.1, 0, SAND), hit(1.26, 0.96, 0.36, 0, 0.12, -0.01),
        # On top: a bell jar with moss, and a globe
        lathe([[0, 0], [0.13, 0], [0.135, 0.01], [0.13, 0.025], [0, 0.026]], -0.4, 1.14, 0, OAK), sph(0.18, 0.06, 0.18, -0.4, 1.15, 0, "greenhouse_moss", sides=14), lathe([[0.112, 0], [0.114, 0.004], [0.112, 0.15], [0.09, 0.21], [0.04, 0.245], [0.012, 0.25], [0.012, 0.268], [0, 0.275]], -0.4, 1.166, 0, GLASS),
        lathe([[0, 0], [0.08, 0], [0.082, 0.01], [0.02, 0.03], [0.012, 0.07]], 0.42, 1.14, 0, BRASS), sph(0.24, 0.24, 0.24, 0.42, 1.21, 0, "#7f98a0 r0.4"), *[b(q, 0.05, q, 0.42 + dx, 1.21 + y, dz, "#a99a68 r0.6", shape="sphere") for q, dx, y, dz in ((0.13, 0.03, 0.13, 0.05), (0.11, -0.05, 0.08, 0.055), (0.09, 0.05, 0.05, 0.06))]], script=S_ + "life_drawers"),
    "lab_life_chair": easy_chair(),
    # The laboratory
    "lab_life_island": prop(island(), script=S_ + "life_bench"),
    "lab_life_microscope": prop(microscope(), script=S_ + "life_microscope"),
    "lab_life_stool": lab_stool(),
    "lab_life_glove_box": prop(glove_box(), script=S_ + "life_glovebox"),
    "lab_life_xray": prop(light_box(), script=S_ + "life_xray"),
    "lab_life_garden": prop([s(3.0, 0.05, 0.68, 0, 0.85, 0, OAK, r=0.008), b(2.94, 0.05, 0.04, 0, 0.88, 0.33, OAK, r=0.006), b(2.9, 0.02, 0.56, 0, 0.3, 0, OAK), *[s(0.05, 0.86, 0.05, x, 0, z, STEEL) for x in (-1.45, 0, 1.45) for z in (-0.28, 0.28)], hit(2.9, 0.85, 0.5, 0, 0, 0),
        *[b(0.03, 1.1, 0.03, x, 0.9, -0.3, STEEL) for x in (-1.4, 1.4)], b(2.83, 0.03, 0.03, 0, 1.97, -0.3, STEEL), *[tube([[x, 0, 0], [x, 0.06, 0.2], [x, 0.03, 0.4]], 0.01, STEEL, 0, 1.96, -0.3) for x in (-1.2, 1.2)],
        *[b(1.32, 0.07, 0.24, x, 1.9, 0.08, ENAMEL, r=0.012) for x in (-0.69, 0.69)], *[cyl(0.032, 1.22, x, 1.27, 0.08 + dz, "#fff4e0 g1.6", turn=[0, 0, 90]) for x in (-0.69, 0.69) for dz in (-0.05, 0.05)],
        b(0.72, 0.15, 0.012, -0.96, 1.35, -0.32, OAK, r=0.004), b(0.7, 0.012, 0.07, -0.96, 1.352, -0.285, OAK, r=0.003), b(0.7, 0.03, 0.006, -0.96, 1.352, -0.248, OAK), *[b(0.03, 0.3, 0.02, x, 1.2, -0.31, STEEL) for x in (-1.28, -0.64)],
        # Below: a sack, spare pots, a trowel
        sph(0.42, 0.42, 0.36, -1.0, 0.3, 0, "#b8a878 r1.0"), b(0.3, 0.12, 0.004, -1.0, 0.44, 0.175, PAPER), *[lathe([[0, 0], [0.066, 0], [0.09, 0.12], [0.098, 0.122], [0.1, 0.145], [0.09, 0.146]], x, 0.32 + i * 0.03, 0.02, "#a8644a r0.9", sides=16) for x, n in ((0.45, 5), (0.75, 3)) for i in range(n)], b(0.3, 0.26, 0.3, 1.15, 0.32, 0, "#8d7a56 r0.9", r=0.006)], script=S_ + "life_garden"),
    "lab_life_wash": prop([*cabinet(1.7, 0.56, 0.86, doors=3, top="#d5d2c4 r0.25"), b(1.7, 0.62, 0.012, 0, 0.9, -0.29, "#d5d2c4 r0.25"), b(0.6, 0.02, 0.4, 0, 0.852, 0.03, "#9ba0a1 r0.3 m0.8"), b(0.54, 0.022, 0.34, 0, 0.853, 0.03, "#6f7677 r0.3 m0.8", r=0.008), cyl(0.05, 0.004, 0, 0.8745, 0.03, DARK)], script=S_ + "life_wash"),
    "lab_life_tap": prop([], script="tap"),
    "lab_life_cupboard": prop([s(0.03, 0.62, 0.32, -0.285, 0, 0, IVORY), s(0.03, 0.62, 0.32, 0.285, 0, 0, IVORY), s(0.6, 0.03, 0.32, 0, 0, 0, IVORY), s(0.6, 0.03, 0.32, 0, 0.59, 0, IVORY), b(0.56, 0.6, 0.012, 0, 0.01, -0.152, SOFT), b(0.54, 0.014, 0.28, 0, 0.3, -0.01, IVORY),
        *[lathe([[0, 0], [0.036, 0], [0.038, 0.004], [0.038, 0.12], [0.02, 0.14], [0.02, 0.16]], -0.19 + i * 0.095, 0.03, -0.03, m, sides=12) for i, m in enumerate(("#c9d3cf r0.1", "#8a9a4c r0.1", "#7a4a34 r0.1", "#c9d3cf r0.1", "#b98a3a r0.1"))], *[b(0.2, 0.05, 0.16, -0.12, 0.314 + i * 0.052, -0.03, "#e9e6dc r0.95", r=0.015) for i in range(4)], cyl(0.12, 0.1, 0.13, 0.314, -0.02, CHROME)],
        script="hinged"),
    "lab_life_tanks": prop(tanks(), script=S_ + "life_tanks"),
    "lab_life_incubator": prop(incubator(), script=S_ + "life_incubator"),
    "lab_life_scale": prop(scale(), script=S_ + "life_scale"),
    "lab_life_shower": prop(shower(), script=S_ + "life_shower"),
    "lab_life_desk": prop(desk(), script=S_ + "life_desk"),
    "lab_life_desk_chair": desk_chair(),
    "lab_life_bin": prop([s(0.4, 0.8, 0.4, 0, 0, 0, SAND, r=0.02), b(0.42, 0.04, 0.42, 0, 0.8, 0, IVORY, r=0.012), b(0.4, 0.34, 0.4, 0, 0.84, 0, IVORY, r=0.03), b(0.34, 0.2, 0.01, 0, 0.9, 0.197, DARK)], script="waste_bin"),
    "lab_life_bookcase": prop(bookcase()), "lab_life_hooks": prop(hooks()), "lab_life_drawings": prop(drawings()), "lab_life_pipes": prop(pipes()),
    "lab_life_facts": prop([b(0.86, 1.06, 0.02, 0, -0.53, 0.01, OAK, r=0.006), *screws([(k * 0.4, j * 0.5) for k in (-1, 1) for j in (-1, 1)], 0.022)], script=S_ + "life_chart"),
}


def sign(id, x, z, y, yaw, text): return P(id, "document", x, z, yaw, y, text="lab_life/" + text, standing=True, fixed=True)
def paper(id, x, z, y, yaw, text): return P(id, "document", x, z, yaw, y, text="lab_life/" + text)


def place():
    hx, hz = HABITAT
    at = lambda x, z: (hx + x, hz + z)
    return {
        "props": [
            P("life_habitat", "lab_life_habitat", hx, hz), P("life_nine", "lab_life_nine", hx, hz), P("life_ball", "lab_life_ball", hx, hz),
            P("life_tent", "lab_life_tent", *at(2.15, 1.18), -123),
            P("life_sun", "lab_life_sun", *at(1.2, -1.85)), P("life_mirror", "lab_life_mirror", *at(2.72, -1.27), -90),
            P("life_hatch", "lab_life_hatch", *at(-W, -1.45), -90),
            P("life_chimes", "lab_life_chimes", 13.35, 14.15, -90), P("life_chair", "lab_life_chair", 12.3, 14.0, 105),
            P("life_pantry", "lab_life_pantry", 9.31, 11.05, 90), P("life_stove", "lab_life_stove", 9.42, 13.1, 90), P("life_record", "lab_life_record", 9.105, 13.1, 90, 1.92),
            P("life_drawers", "lab_life_drawers", 11.0, 14.6, 180), P("life_tape", "lab_life_tape", 9.55, 9.4), P("life_facts", "lab_life_facts", 10.45, 9.105, 0, 1.55),
            sign("life_care", hx - W - 0.055, hz - 0.8, 1.45, -90, "care"), sign("life_mural_label", hx - W - 0.03, hz + 0.95, 1.1, -90, "mural"),
            P("life_specimens_bin", "lab_life_bin", 9.35, 14.55, 90),
            # The laboratory
            P("life_island", "lab_life_island", 15.7, 4.9), P("life_microscope", "lab_life_microscope", 14.75, 5.02, 0, 0.92), P("life_stool_1", "lab_life_stool", 14.75, 5.75), P("life_stool_2", "lab_life_stool", 16.2, 5.75),
            P("life_glove_box", "lab_life_glove_box", 19.49, 3.55, -90), sign("life_glove_notice", 19.838, 2.6, 1.6, -90, "glove_box"),
            P("life_xray", "lab_life_xray", 19.845, 6.35, -90),
            P("life_garden", "lab_life_garden", 9.46, 3.15, 90), sign("life_seed_note", 9.112, 3.4, 1.35, 90, "seeds"),
            P("life_wash", "lab_life_wash", 11.25, 1.71), P("life_tap", "lab_life_tap", 11.25, 1.74), P("life_cupboard_1", "lab_life_cupboard", 10.85, 1.575, 0, 1.75, door=[0.58, 0.6, 0.02], at=[0, 0.31, 0.17], material=IVORY, title="cupboard"), P("life_cupboard_2", "lab_life_cupboard", 11.65, 1.575, 0, 1.75, door=[0.58, 0.6, 0.02], at=[0, 0.31, 0.17], material=IVORY, title="cupboard", right=True),
            P("life_tanks", "lab_life_tanks", 15.75, 1.62), sign("life_tank_label", 15.75, 1.412, 1.72, 0, "tanks"),
            P("life_incubator_1", "lab_life_incubator", 17.35, 1.68), P("life_incubator_2", "lab_life_incubator", 18.35, 1.68, batch=1), P("life_bin", "lab_life_bin", 19.55, 1.75, -45),
            P("life_scale", "lab_life_scale", 13.95, 8.895, 180), sign("life_scale_notice", 13.3, 8.888, 1.55, 180, "scale"), sign("life_eye_chart", 10.95, 8.888, 1.6, 180, "eye_chart"),
            P("life_shower", "lab_life_shower", 18.8, 8.895, 180),
            P("life_bookcase", "lab_life_bookcase", 19.66, 4.85, -90), P("life_hooks", "lab_life_hooks", 13.85, 9.105, 0, 1.0), P("life_drawings", "lab_life_drawings", 11.2, 14.845, 180, 1.95), P("life_pipes", "lab_life_pipes", 14.5, 5.15),
            P("life_desk", "lab_life_desk", 9.47, 7.95, 90), P("life_desk_chair", "lab_life_desk_chair", 10.15, 8.05, -90),
            paper("life_notebook", 9.62, 8.08, 0.768, 90, "notebook"), paper("life_letter", 9.65, 7.65, 0.807, 96, "growth"),
        ],
        "lights": [
            Lt("life_habitat_light", hx, hz - 1.0, 2.62, (3.0, 0.3), 1.3, 5.0, "#fff0d2", panel=False), Lt("life_habitat_light_back", hx, hz + 0.9, 2.62, (3.0, 0.3), 1.2, 5.0, "#ffe9c4", panel=False),
            Lt("life_garden_light", 9.55, 3.15, 1.85, (0.3, 2.4), 0.9, 2.6, "#fff2d8", panel=False), desk_glow("life_desk_glow", 9.55, 8.4, 1.15, 0.5, 2.2),
            tubes("life_light_south", 17.0, 7.6, e=0.6, r=5), tubes("life_specimens_west", 11.2, 11.6, e=0.7, r=5),
        ],
    }


NINE = "Generated/Props/"
VIEWS = [
    {"name": "door", "at": [12.1, 1.67, 9.6], "yaw": 235, "pitch": -10}, {"name": "window", "at": [16.2, 1.6, 7.7], "yaw": 180, "pitch": -10},
    {"name": "habitat", "at": [13.2, 1.5, 10.7], "yaw": 238, "pitch": -14}, {"name": "inside", "at": [14.9, 1.2, 12.5], "yaw": 262, "pitch": -12},
    {"name": "kitchen", "at": [12.0, 1.6, 12.3], "yaw": 95, "pitch": -8}, {"name": "stove", "at": [10.4, 1.6, 13.3], "yaw": 85, "pitch": -28},
    {"name": "corner", "at": [10.9, 1.6, 11.6], "yaw": 215, "pitch": -10}, {"name": "north_wall", "at": [10.6, 1.6, 11.6], "yaw": 10, "pitch": -8},
    {"name": "lab", "at": [13.4, 1.67, 2.2], "yaw": 215, "pitch": -8}, {"name": "lab_east", "at": [16.9, 1.6, 7.6], "yaw": 305, "pitch": -6},
    {"name": "lab_west", "at": [13.3, 1.6, 6.4], "yaw": 60, "pitch": -8}, {"name": "tanks", "at": [16.4, 1.55, 3.4], "yaw": 5, "pitch": -10},
    {"name": "garden", "at": [10.9, 1.55, 3.6], "yaw": 95, "pitch": -14}, {"name": "desk", "at": [10.9, 1.6, 7.0], "yaw": 125, "pitch": -20},
    {"name": "scale", "at": [14.6, 1.6, 6.6], "yaw": 165, "pitch": -6}, {"name": "xray", "at": [18.3, 1.6, 6.35], "yaw": 270, "pitch": -8},
    {"name": "island", "at": [15.0, 1.6, 6.6], "yaw": 350, "pitch": -16},
    {"name": "use_microscope", "at": [14.75, 1.6, 6.0], "yaw": 0, "pitch": 0, "station": NINE + "LifeMicroscope/Station", "use": True},
    {"name": "use_glove_box", "at": [18.6, 1.6, 3.55], "yaw": 270, "pitch": 0, "station": NINE + "LifeGloveBox/Station", "use": True},
]


def lighten(props):
    """A rounded box costs 300 triangles, and a cylinder 128. Small ones do with fewer,
    and an edge rounded by 15 mm or less looks the same sharp."""
    for one in props.values():
        for box in one.get("boxes", []):
            wide = max(box["size"][0], box["size"][2])
            shape = box.get("shape", "box")
            if shape == "box" and box.get("radius", 1) <= 0.015:
                del box["radius"]
            elif shape == "box" and box.get("radius", 0) == 0.024: # The folds of hanging coats.
                r, high = 0.027, box["size"][1]
                box.pop("radius")
                box.update(shape="lathe", points=[[0, 0], [rn(r * 0.7), 0.006], [r, 0.024], [r, rn(high - 0.024)], [rn(r * 0.7), rn(high - 0.006)], [0, high]], sides=10)
            elif shape == "cylinder" and wide < 0.12 and not box.get("solid", True):
                box.update(shape="lathe", points=[[0, 0], [rn(wide / 2), 0], [rn(wide / 2), box["size"][1]], [0, box["size"][1]]], sides=10 if wide < 0.05 else 16)
            elif shape == "sphere":
                box["sides"] = min(box.get("sides", 24), 8 if min(box["size"]) < 0.01 else 18)
            if box.get("shape") == "lathe" and wide < 0.1:
                box["sides"] = min(box.get("sides", 24), 8 if wide < 0.02 else 12)


lighten(PROPS)
