"""Levels 19 and 20 of the Lapwing Athletic Club: weights, cardio and the running track.

Run gym_floor.py, which calls this. Moving parts are in game/props/gym/training_*.gd,
and the numbers there match the shelves and posts here.
"""
from gym_kit import *

G = "gym/training_"
CHROME = "#cfd2d6 r0.26 m0.5" # Half metal, so it stays bright where there is little to mirror
RED = "#a8432e r0.9"
PAPER, DARK = "#f1ece0 r0.5", "#1d1f24 r0.7"
PAD = "#f2b632 r0.38" # Vinyl
FRAME = "#f1ece0 r0.35" # White enamel
GLOBE = "light_panel"
R90 = [0, 0, 90]
F90 = [90, 0, 0]


def pad(w, h, d, x, y, z, mat=PAD, turn=None, solid=False):
    return b(w, h, d, x, y, z, mat, r=min(h, d, w) * 0.42, turn=turn, solid=solid)


def bar(points, rad=0.024, mat=CHROME, x=0, y=0, z=0, sides=12):
    return tube(points, rad, mat, x, y, z, sides)


def feet(w, d, h=0.03): return [b(0.07, h, 0.05, x * w, 0, z * d, DARK, r=0.01) for x in (-1, 1) for z in (-1, 1)]


# --- Weights -----------------------------------------------------------------

def bench_press():
    q = [pad(0.29, 0.09, 1.24, 0, 0.37, 0.16)]
    q += [b(0.06, 0.05, 1.3, 0, 0.32, 0.14, FRAME, r=0.012), b(0.06, 0.32, 0.06, 0, 0.02, 0.66, FRAME, r=0.012), b(0.5, 0.045, 0.06, 0, 0, 0.66, FRAME, r=0.012)]
    q += [b(0.06, 0.32, 0.06, 0, 0.02, -0.42, FRAME, r=0.012), b(1.12, 0.05, 0.07, 0, 0, -0.6, FRAME, r=0.012)]
    for x in (-0.5, 0.5):
        q += [s(0.06, 0.98, 0.07, x, 0.02, -0.6, FRAME, r=0.012), b(0.05, 0.03, 0.11, x, 0.985, -0.565, CHROME, r=0.006), b(0.05, 0.085, 0.022, x, 0.99, -0.515, CHROME, r=0.006),
              b(0.05, 0.13, 0.022, x, 0.99, -0.61, CHROME, r=0.006), b(0.066, 0.1, 0.074, x, 0.5, -0.6, YELLOW, r=0.012)]
        q += [bar([[x, 0.03, -0.58], [x * 1.02, 0.03, 0.05]], 0.022, FRAME), b(0.05, 0.02, 0.28, x, 0.62, -0.46, CHROME, r=0.006)]
    q += [b(1.0, 0.05, 0.05, 0, 0.2, -0.6, FRAME, r=0.012), hit(0.36, 0.46, 1.3, 0, 0, 0.14)]
    return prop(q, script=G + "bench_press")


def squat_rack():
    # A maple platform with rubber where the plates land, and a rack at its north end.
    q = [s(2.7, 0.05, 2.5, 0, 0, 0.5, OAK)]
    q += [b(0.72, 0.008, 2.3, x, 0.05, 0.5, "gym_rubber") for x in (-0.97, 0.97)]
    q += [b(2.74, 0.052, 0.03, 0, 0, z, YELLOW) for z in (-0.765, 1.765)] + [b(0.03, 0.052, 2.56, x, 0, 0.5, YELLOW) for x in (-1.365, 1.365)]
    for x in (-0.56, 0.56):
        q += [s(0.075, 2.15, 0.075, x, 0.05, -0.5, FRAME, r=0.014), b(0.09, 0.03, 0.9, x, 0.05, -0.12, FRAME, r=0.012), b(0.05, 0.03, 0.13, x, 1.37, -0.41, CHROME, r=0.006),
              b(0.05, 0.08, 0.022, x, 1.375, -0.35, CHROME, r=0.006), b(0.05, 0.03, 0.82, x, 0.62, -0.08, CHROME, r=0.008), s(0.05, 0.6, 0.05, x, 0.05, 0.3, FRAME, r=0.01), b(0.082, 0.16, 0.082, x, 1.8, -0.5, YELLOW, r=0.014)]
        q += [cyl(0.014, 0.003, x, 0.3 + i * 0.1, -0.4615, DARK, turn=F90) for i in range(15)]
    q += [b(1.12, 0.075, 0.075, 0, 2.12, -0.5, FRAME, r=0.014), b(1.12, 0.06, 0.05, 0, 0.35, -0.5, FRAME, r=0.012)]
    return prop(q, script=G + "bench_press")


def plate_tree():
    q = [b(0.62, 0.05, 0.07, 0, 0, z, FRAME, r=0.012) for z in (-0.24, 0.24)] + [b(0.07, 0.05, 0.5, 0, 0, 0, FRAME, r=0.012), s(0.075, 1.42, 0.075, 0, 0.03, 0, FRAME, r=0.014), hit(0.5, 1.0, 0.2, 0, 0, 0)]
    q += [cyl(0.045, 0.5, 0, 0.42 - 0.25, 0, CHROME, turn=R90), cyl(0.045, 0.42, 0, 0.95 - 0.21, 0, CHROME, turn=R90), cyl(0.045, 0.2, 0.08, 1.26 - 0.1, 0, CHROME, turn=R90)]
    q += [sph(0.06, 0.05, 0.06, 0, 1.44, 0, ORANGE)]
    return prop(q, script=G + "plate_tree")


def dumbbell_rack():
    q = []
    for x in (-1.2, 1.2):
        q += [b(0.05, 0.86, 0.05, x, 0, -0.17, FRAME, r=0.01), b(0.05, 0.05, 0.62, x, 0, 0.06, FRAME, r=0.01), bar([[x, 0.84, -0.17], [x, 0.7, 0.2], [x, 0.05, 0.34]], 0.022, FRAME)]
    for y, z in ((0.79, -0.03), (0.4, 0.1)): # Tilted trays, five pairs on each.
        q += [b(2.36, 0.022, 0.4, 0, y - 0.03, z, CHROME, r=0.008, turn=[15, 0, 0]), b(2.36, 0.05, 0.02, 0, y - 0.072, z + 0.225, YELLOW, r=0.006)]
    return prop(q + [hit(2.46, 0.36, 0.6, 0, 0, 0.04), hit(2.46, 0.75, 0.2, 0, 0, -0.2)], script=G + "rack")


def kettlebell_rack():
    q = [b(1.24, 0.04, 0.36, 0, 0.28, 0, OAK, r=0.01)] + [b(0.05, 0.28, 0.32, x, 0, 0, FRAME, r=0.012) for x in (-0.56, 0.56)]
    return prop(q + [b(1.12, 0.05, 0.03, 0, 0.12, -0.12, FRAME, r=0.01), b(1.24, 0.03, 0.012, 0, 0.285, 0.183, YELLOW), hit(1.24, 0.31, 0.36, 0, 0, 0)], script=G + "rack")


def ball_rack():
    q = []
    for x in (-0.38, 0.38):
        q += [b(0.045, 1.02, 0.045, x, 0, z, FRAME, r=0.01) for z in (-0.13, 0.13)] + [b(0.045, 0.045, 0.3, x, 1.0, 0, FRAME, r=0.01)]
    for y in (0.4, 0.86):
        q += [cyl(0.024, 0.78, 0, y - 0.39 + 0.025, z, CHROME, turn=R90) for z in (-0.1, 0.1)]
    return prop(q + [hit(0.84, 1.05, 0.16, 0, 0, 0)], script=G + "rack")


def pulldown():
    q = [b(0.09, 0.05, 1.5, 0, 0, -0.12, FRAME, r=0.014), b(0.8, 0.05, 0.08, 0, 0, -0.76, FRAME, r=0.014), b(0.6, 0.05, 0.08, 0, 0, 0.6, FRAME, r=0.014)]
    q += [s(0.05, 2.2, 0.06, x, 0, -0.62, FRAME, r=0.012) for x in (-0.19, 0.19)] + [b(0.5, 0.07, 0.09, 0, 2.15, -0.62, FRAME, r=0.014), b(0.08, 0.07, 0.76, 0, 2.15, -0.28, FRAME, r=0.014)]
    q += [cyl(0.018, 1.9, x, 0.26, -0.62, CHROME) for x in (-0.09, 0.09)] + [b(0.36, 0.045, 0.16, 0, 0.255, -0.62, DARK, r=0.01)]
    q += [cyl(0.12, 0.025, 0, 2.1, z, DARK, turn=R90) for z in (-0.02, -0.56)] + [tube([[0, 2.17, -0.02], [0, 2.17, -0.56]], 0.0035, DARK)]
    q += [pad(0.4, 0.08, 0.36, 0, 0.42, 0.34), b(0.07, 0.4, 0.07, 0, 0.03, 0.34, FRAME, r=0.012), pad(0.46, 0.1, 0.12, 0, 0.62, 0.1), b(0.05, 0.62, 0.05, 0, 0.03, 0.06, FRAME, r=0.01)]
    q += [hit(0.5, 2.2, 0.3, 0, 0, -0.64), hit(0.42, 0.5, 0.4, 0, 0, 0.34)]
    return prop(q, script=G + "stack")


def leg_press():
    q = [b(0.08, 0.06, 1.7, 0, 0, 0.05, FRAME, r=0.014), b(1.0, 0.06, 0.08, -0.3, 0, -0.76, FRAME, r=0.014), b(0.7, 0.06, 0.08, 0, 0, 0.84, FRAME, r=0.014)]
    q += [s(0.05, 2.1, 0.06, -0.62 + x, 0, -0.42, FRAME, r=0.012) for x in (-0.19, 0.19)] + [b(0.5, 0.07, 0.09, -0.62, 2.04, -0.42, FRAME, r=0.014), b(0.5, 0.05, 0.36, -0.62, 0, -0.42, FRAME, r=0.014)]
    q += [cyl(0.018, 1.8, -0.62 + x, 0.26, -0.42, CHROME) for x in (-0.09, 0.09)] + [b(0.36, 0.045, 0.16, -0.62, 0.255, -0.42, DARK, r=0.01)]
    q += [bar([[-0.4, 0.3, -0.42], [-0.12, 0.32, -0.42]], 0.02, DARK), s(0.07, 1.05, 0.07, 0, 0.03, -0.78, FRAME, r=0.014), bar([[-0.62, 2.08, -0.44], [-0.3, 1.9, -0.7], [0, 1.05, -0.78]], 0.02, FRAME)]
    q += [pad(0.44, 0.09, 0.42, 0, 0.42, 0.52), pad(0.44, 0.72, 0.09, 0, 0.5, 0.79, turn=[14, 0, 0]), b(0.08, 0.42, 0.08, 0, 0.03, 0.56, FRAME, r=0.014), b(0.06, 0.7, 0.05, 0, 0.3, 0.9, FRAME, r=0.012, turn=[14, 0, 0])]
    for x in (-0.28, 0.28):
        q += [bar([[x, 0.4, 0.6], [x, 0.56, 0.52], [x, 0.56, 0.32]], 0.013), cyl(0.034, 0.12, x, 0.5, 0.36, DARK, turn=F90)]
    q += [hit(0.5, 1.0, 0.62, 0, 0, 0.66), hit(0.5, 2.0, 0.26, -0.62, 0, -0.42)]
    return prop(q, script=G + "stack")


def pull_up():
    q = [cyl(0.034, 1.26, 0, 2.3 - 0.63, 0, CHROME, turn=R90)]
    for x in (-0.64, 0.64):
        q += [s(0.07, 2.36, 0.07, x, 0, 0, FRAME, r=0.014), b(0.09, 0.05, 1.0, x, 0, 0, FRAME, r=0.014), b(0.076, 0.14, 0.076, x, 2.0, 0, YELLOW, r=0.014), bar([[x, 0.05, 0.42], [x, 0.7, 0.03]], 0.02, FRAME), bar([[x, 0.05, -0.42], [x, 0.7, -0.03]], 0.02, FRAME)]
        q += [cyl(0.045, 0.14, x * 0.6, 2.23, 0, DARK, turn=R90)]
    q += [b(1.2, 0.05, 0.05, 0, 0.0, -0.44, FRAME, r=0.012), b(1.1, 0.03, 0.8, 0, 0, 0.05, COBALT, r=0.012)]
    return prop(q, script=G + "pull_up")


def chalk_stand():
    q = [lathe([[0, 0], [0.17, 0], [0.17, 0.02], [0.03, 0.05], [0.024, 0.08], [0.024, 0.74], [0.05, 0.78], [0, 0.78]], 0, 0, 0, CHROME)]
    q += [lathe([[0, 0], [0.08, 0], [0.17, 0.05], [0.2, 0.13], [0.192, 0.135], [0.16, 0.06], [0.07, 0.018], [0, 0.018]], 0, 0.77, 0, YELLOW, sides=32), lathe([[0, 0.0], [0.155, 0.0], [0.09, 0.02], [0, 0.022]], 0, 0.84, 0, "#ffffff r1", sides=20)]
    q += [b(0.06, 0.03, 0.045, 0.05, 0.855, 0.03, "#ffffff r1", r=0.008, turn=[4, 30, 6]), b(0.05, 0.03, 0.04, -0.06, 0.855, -0.01, "#fbfaf6 r1", r=0.008, turn=[0, -20, 9])]
    return prop(q + [hit(0.36, 0.9, 0.36, 0, 0, 0)], script=G + "chalk")


def belt_machine():
    q = [s(0.78, 0.07, 0.86, 0, 0, 0, FRAME, r=0.03), b(0.6, 0.008, 0.5, 0, 0.07, 0.14, "gym_rubber"), s(0.12, 1.0, 0.1, 0, 0.05, -0.36, FRAME, r=0.03)]
    q += [b(0.36, 0.3, 0.16, 0, 0.94, -0.36 - 0.08, FRAME, r=0.05), b(0.3, 0.05, 0.012, 0, 0.98, -0.357, YELLOW, r=0.005), cyl(0.12, 0.012, 0, 1.2 - 0.006, -0.361, PAPER, turn=F90)]
    q += [cyl(0.05, 0.12, x, 0.92, -0.3, CHROME, turn=F90) for x in (-0.13, 0.13)]
    for x in (-0.36, 0.36):
        q += [bar([[x, 0.05, -0.32], [x, 0.98, -0.32], [x, 1.04, -0.26], [x, 1.04, 0.02]], 0.017), cyl(0.045, 0.14, x, 0.97, -0.06, DARK, turn=F90)]
    return prop(q, script=G + "belt_machine")


def balance():
    return prop([b(1.3, 0.025, 1.0, 0, 0, 0, SKY, r=0.012), b(1.1, 0.002, 0.06, 0, 0.0245, 0.36, PAPER)], script=G + "balance")


def mirror():
    q = [b(4.5, 0.05, 0.03, 0, y, 0.015, CHROME, r=0.008) for y in (0.455, 2.255)] + [b(0.04, 1.85, 0.03, x, 0.455, 0.015, CHROME, r=0.008) for x in (-2.23, 2.23)]
    return prop(q + [b(4.44, 1.8, 0.01, 0, 0.48, 0.005, "#2a2f36 r0.4")], script=G + "mirror")


def mat(color, w=1.0, d=2.0, stripe=PAPER):
    return prop([b(w, 0.03, d, 0, 0, 0, color, r=0.014)] + [b(w * 0.9, 0.0015, 0.05, 0, 0.0297, z * (d / 2 - 0.14), stripe) for z in (-1, 1)])


# --- Cardio ------------------------------------------------------------------

def treadmill():
    q = [s(0.8, 0.11, 1.78, 0, 0.03, 0.02, FRAME, r=0.03), b(0.6, 0.075, 0.06, 0, 0.1, -0.8, FRAME, r=0.02)]
    for x in (-0.33, 0.33):
        q += [b(0.13, 0.055, 1.6, x, 0.135, 0.0, FRAME, r=0.02), b(0.09, 0.004, 1.5, x, 0.189, 0.0, DARK)]
        q += [bar([[x * 1.1, 0.14, -0.62], [x * 1.1, 1.0, -0.62]], 0.021), bar([[x * 1.1, 0.14, 0.2], [x * 1.1, 0.9, 0.16], [x * 1.1, 1.0, 0.06], [x * 1.1, 1.0, -0.62]], 0.019), cyl(0.046, 0.42, x * 1.1, 0.79, -0.24, DARK, turn=F90)]
    q += [b(0.72, 0.2, 0.1, 0, 1.09, -0.69, INK, r=0.035, turn=[-28.6, 0, 0]), b(0.74, 0.06, 0.12, 0, 1.0, -0.66, YELLOW, r=0.025)]
    q += [b(0.05, 0.1, 0.05, x, 1.0 - 0.06, -0.64, CHROME, r=0.01) for x in (-0.33, 0.33)]
    q += [cyl(0.05, 0.02, 0.29, 1.2, -0.65, "#c8321e r0.4", turn=[61.4, 0, 0]), hit(0.8, 1.2, 0.14, 0, 0, -0.7)]
    return prop(q, script=G + "treadmill")


def bike():
    q = [b(0.5, 0.05, 0.07, 0, 0, z, FRAME, r=0.014) for z in (-0.62, 0.5)] + [b(0.07, 0.06, 1.1, 0, 0.02, -0.06, FRAME, r=0.014)]
    q += [bar([[0, 0.05, 0.36], [0, 0.42, 0.06], [0, 0.84, 0.2]], 0.026, FRAME), bar([[0, 0.42, 0.06], [0, 0.72, -0.32]], 0.024, FRAME), cyl(0.028, 0.16, 0, 0.8, 0.2, CHROME)]
    q += [b(0.02, 0.44, 0.04, x, 0.04, -0.52, FRAME, r=0.008) for x in (-0.09, 0.09)] + [bar([[0, 0.7, -0.3], [0, 1.16, -0.34]], 0.022)]
    ring = [[0, 0.46 + 0.25 * math.sin(a), -0.52 + 0.25 * math.cos(a)] for a in [math.tau * i / 28 for i in range(29)]]
    q += [tube([[x, p[1], p[2]] for p in ring], 0.006, CHROME, sides=6) for x in (-0.075, 0.075)]
    q += [tube([[x, 0.46 + 0.05 * math.sin(a), -0.52 + 0.05 * math.cos(a)], [x, 0.46 + 0.25 * math.sin(a), -0.52 + 0.25 * math.cos(a)]], 0.003, CHROME, sides=5) for x in (-0.075, 0.075) for a in [math.tau * i / 12 for i in range(12)]]
    q += [bar([[-0.27, 1.08, 0.0], [-0.27, 1.12, -0.12], [-0.2, 1.15, -0.32], [0, 1.16, -0.34], [0.2, 1.15, -0.32], [0.27, 1.12, -0.12], [0.27, 1.08, 0.0]], 0.014)]
    q += [cyl(0.034, 0.12, x, 1.04, -0.03, DARK, turn=[70, 0, 0]) for x in (-0.27, 0.27)]
    q += [b(0.28, 0.16, 0.05, 0, 1.15, -0.33, INK, r=0.02, turn=[-34.4, 0, 0]), lathe([[0, 0], [0.03, 0], [0.05, 0.05], [0.052, 0.06], [0.045, 0.06], [0, 0.03]], 0, 1.03, -0.42, CHROME, turn=[-90, 0, 0])]
    q += [lathe([[0, 0], [0.05, 0.0], [0.115, 0.02], [0.13, 0.05], [0.1, 0.075], [0, 0.082]], 0, 0.93, 0.24, PAD, sides=20), pad(0.09, 0.06, 0.22, 0, 0.935, 0.08), hit(0.42, 0.95, 1.05, 0, 0, -0.1)]
    return prop(q, script=G + "bike")


def rower():
    q = [b(0.07, 0.07, 2.0, 0, 0.2, 0.06, CHROME, r=0.014), b(0.5, 0.05, 0.07, 0, 0, 1.0, FRAME, r=0.014), b(0.06, 0.24, 0.06, 0, 0.02, 1.0, FRAME, r=0.012), b(0.56, 0.05, 0.07, 0, 0, -1.2, FRAME, r=0.014), b(0.07, 0.05, 0.5, 0, 0.0, -1.0, FRAME, r=0.014)]
    q += [b(0.14, 0.56, 0.04, 0, 0.03, -0.8, FRAME, r=0.012)]
    ring = [[0, 0.42 + 0.24 * math.sin(a), -1.02 + 0.24 * math.cos(a)] for a in [math.tau * i / 28 for i in range(29)]]
    q += [tube([[x, p[1], p[2]] for p in ring], 0.008, CHROME, sides=6) for x in (-0.07, 0.07)]
    q += [tube([[x, 0.42 + 0.05 * math.sin(a), -1.02 + 0.05 * math.cos(a)], [x, 0.42 + 0.24 * math.sin(a), -1.02 + 0.24 * math.cos(a)]], 0.003, CHROME, sides=5) for x in (-0.07, 0.07) for a in [math.tau * i / 12 for i in range(12)]]
    q += [b(0.13, 0.012, 0.3, x, 0.36, -0.6, DARK, r=0.005, turn=[-50, 0, 0]) for x in (-0.13, 0.13)] + [b(0.12, 0.02, 0.012, x, 0.4, -0.585, YELLOW, r=0.005, turn=[-50, 0, 0]) for x in (-0.13, 0.13)] + [cyl(0.03, 0.4, 0, 0.13, -0.68, CHROME, turn=R90)]
    q += [bar([[0, 0.55, -0.8], [0, 0.84, -0.92]], 0.018), b(0.47, 0.22, 0.05, 0, 0.82, -0.88, INK, r=0.02), b(0.47, 0.03, 0.054, 0, 0.8, -0.88, YELLOW, r=0.01), hit(0.4, 0.45, 2.1, 0, 0, 0.0)]
    return prop(q, script=G + "rower")


def climber():
    q = [s(0.78, 0.07, 1.14, 0, 0, -0.02, FRAME, r=0.03), s(0.44, 1.32, 0.16, 0, 0.05, -0.52, FRAME, r=0.04), b(0.46, 0.05, 0.164, 0, 0.7, -0.52, YELLOW, r=0.02), b(0.46, 0.05, 0.164, 0, 0.78, -0.52, COBALT, r=0.02)]
    q += [b(0.52, 0.24, 0.07, 0, 1.34, -0.51, INK, r=0.03, turn=[-24, 0, 0])]
    for x in (-0.36, 0.36):
        q += [bar([[x, 0.06, 0.36], [x, 1.02, 0.3], [x, 1.1, 0.2], [x, 1.1, -0.5]], 0.018), cyl(0.045, 0.4, x, 0.9, 0.0, DARK, turn=F90)]
    q += [bar([[x, 0.1, -0.3], [x, 0.34, -0.12]], 0.024, DARK) for x in (-0.15, 0.15)] + [b(0.5, 0.12, 0.3, 0, 0.06, 0.38, FRAME, r=0.02, solid=True), b(0.46, 0.006, 0.26, 0, 0.18, 0.38, "gym_rubber")]
    return prop(q, script=G + "climber")


# --- Small things ------------------------------------------------------------

def towels():
    q = [s(1.0, 0.04, 0.38, 0, 0.88, 0, OAK, r=0.01), s(1.0, 0.04, 0.38, 0, 0.42, 0, OAK, r=0.01), b(1.0, 0.03, 0.012, 0, 0.885, 0.19, YELLOW)] + [b(0.05, 0.88, 0.34, x, 0, 0, FRAME, r=0.012) for x in (-0.46, 0.46)]
    q += [lathe([[0, 0], [0.13, 0], [0.16, 0.24], [0.15, 0.24], [0.12, 0.01], [0, 0.01]], 0.24, 0.46, 0, CHROME), hit(1.0, 0.9, 0.38, 0, 0, 0)]
    return prop(q, script=G + "towels", models=[{"scene": "res://art/models/gym_towels/gym_towels.gltf", "at": [0, 0, 0], "only": ["Training"]}])


def scale():
    q = [s(0.4, 0.07, 0.52, 0, 0.02, 0.02, FRAME, r=0.02), b(0.34, 0.012, 0.36, 0, 0.088, 0.06, "gym_rubber"), b(0.06, 1.3, 0.06, 0, 0.05, -0.2, FRAME, r=0.014), b(0.16, 0.05, 0.05, 0, 1.28, -0.2, FRAME, r=0.014)]
    q += [b(0.62, 0.02, 0.05, 0.02, 1.33, -0.17, CHROME, r=0.006), b(0.012, 0.13, 0.03, 0.315, 1.34, -0.16, CHROME, r=0.004), cyl(0.018, 0.5, 0, 1.4, -0.215, CHROME), b(0.14, 0.02, 0.02, 0.05, 1.88, -0.215, CHROME, r=0.004), sph(0.05, 0.03, 0.05, 0, 1.34, -0.2, ORANGE)]
    return prop(q + [hit(0.12, 1.5, 0.1, 0, 0, -0.2)], script=G + "scale")


def fountain():
    q = [s(0.46, 0.3, 0.34, 0, 0.66, 0.17, CHROME, r=0.05), b(0.5, 0.75, 0.04, 0, 0.55, 0.02, CHROME, r=0.012), b(0.36, 0.022, 0.24, 0, 0.95, 0.17, "#2a2e33 r0.3 m1", r=0.05), cyl(0.045, 0.006, 0.06, 0.972, 0.17, DARK)]
    q += [bar([[-0.1, 0.94, 0.16], [-0.1, 0.99, 0.16], [-0.095, 1.005, 0.16]], 0.011), cyl(0.05, 0.02, 0.17, 0.84, 0.335, CHROME, turn=F90), b(0.3, 0.05, 0.012, 0, 0.72, 0.336, YELLOW, r=0.005)]
    return prop(q, script=G + "fountain")


def bell():
    return prop([b(0.27, 0.44, 0.055, 0, -0.24, 0.0275, FRAME, r=0.03), b(0.05, 0.14, 0.03, 0, 0.18, 0.016, FRAME, r=0.01)], script=G + "bell")


def radio():
    q = [b(0.36, 0.23, 0.12, 0, 0, 0, YELLOW, r=0.03), b(0.32, 0.19, 0.004, 0, 0.02, 0.0592, INK, r=0.002), b(0.15, 0.034, 0.002, 0.075, 0.168, 0.0605, "#7a6a48 r0.4")]
    q += [cyl(0.0055, 0.002, -0.085 + 0.012 * x, 0.11 + 0.012 * y - 0.001, 0.0612, "#8d8f95 r0.4 m1", turn=F90) for x in range(-4, 5) for y in range(-4, 5) if x * x + y * y < 20]
    q += [cyl(0.034, 0.018, x, 0.075, 0.069, CHROME, turn=F90) for x in (0.035, 0.115)] + [bar([[-0.15, 0.22, 0], [-0.15, 0.3, 0], [0.15, 0.3, 0], [0.15, 0.22, 0]], 0.008), cyl(0.006, 0.42, 0.16, 0.2, -0.04, CHROME, turn=[0, 0, -28])]
    return prop(q, script=G + "radio")


def desk():
    q = [s(1.3, 0.035, 0.6, 0, 0.72, 0, PAPER, r=0.012), b(1.3, 0.02, 0.012, 0, 0.728, 0.3, YELLOW)] + [bar([[x, 0.72, -0.24], [x, 0.02, -0.24], [x, 0.02, 0.24], [x, 0.72, 0.24]], 0.016) for x in (-0.58, 0.58)]
    q += [b(0.36, 0.24, 0.5, 0.36, 0.48, 0, INK, r=0.012), b(0.32, 0.1, 0.012, 0.36, 0.6, 0.25, YELLOW, r=0.004), b(0.32, 0.1, 0.012, 0.36, 0.49, 0.25, YELLOW, r=0.004), b(0.1, 0.012, 0.02, 0.36, 0.645, 0.262, CHROME), b(0.1, 0.012, 0.02, 0.36, 0.535, 0.262, CHROME)]
    q += [lathe([[0, 0], [0.036, 0], [0.04, 0.1], [0.036, 0.1], [0.033, 0.006], [0, 0.006]], 0.52, 0.755, -0.15, ORANGE)] + [cyl(0.007, 0.15, 0.52 + dx, 0.765, -0.15 + dz, c, turn=[dz * 500, 0, -dx * 500]) for dx, dz, c in ((0.015, 0.01, YELLOW), (-0.014, 0.008, COBALT), (0.002, -0.017, PAPER))]
    return prop(q + [hit(1.3, 0.7, 0.55, 0, 0, 0)])


def stool():
    return prop([lathe([[0, 0], [0.19, 0], [0.19, 0.015], [0.03, 0.04], [0.025, 0.06], [0.025, 0.42], [0, 0.42]], 0, 0, 0, CHROME), lathe([[0, 0], [0.15, 0], [0.18, 0.025], [0.18, 0.055], [0.15, 0.08], [0, 0.085]], 0, 0.41, 0, PAD, sides=28), hit(0.34, 0.46, 0.34, 0, 0, 0)],
                seats=[{"at": [0, 0.49, 0], "yaw": 180, "size": [0.4, 0.62, 0.4]}])


def settee(wide=1.7, color=PAD):
    """A chrome frame and two rounded cushions. Everybody sits down after the last set."""
    n = 3 if wide > 1.4 else 2
    each = (wide - 0.1) / n
    q = [pad(each - 0.02, 0.13, 0.56, (i - (n - 1) / 2) * each, 0.32, 0.03, color) for i in range(n)] + [pad(each - 0.02, 0.34, 0.12, (i - (n - 1) / 2) * each, 0.42, -0.24, color, turn=[-12, 0, 0]) for i in range(n)]
    q += [bar([[x, 0.02, 0.26], [x, 0.3, 0.26], [x, 0.3, -0.22], [x, 0.7, -0.31]], 0.016) for x in (-wide / 2 + 0.04, wide / 2 - 0.04)] + [bar([[x, 0.02, 0.26], [x, 0.02, -0.28], [x, 0.3, -0.22]], 0.016) for x in (-wide / 2 + 0.04, wide / 2 - 0.04)]
    q += [bar([[-wide / 2 + 0.04, 0.3, z], [wide / 2 - 0.04, 0.3, z]], 0.014) for z in (0.24, -0.2)] + [hit(wide, 0.45, 0.62, 0, 0, 0), hit(wide, 0.75, 0.1, 0, 0, -0.27)]
    return prop(q, seats=[{"at": [rn((i - (n - 1) / 2) * each), 0.45, 0.06], "size": [rn(each - 0.03), 0.8, 0.6]} for i in range(n)])


def low_bench():
    q = [pad(1.5, 0.09, 0.36, 0, 0.36, 0)] + [bar([[x, 0.36, -0.12], [x, 0.02, -0.14], [x, 0.02, 0.14], [x, 0.36, 0.12]], 0.016) for x in (-0.62, 0.62)]
    return prop(q + [hit(1.5, 0.44, 0.36, 0, 0, 0)], seats=[{"at": [x, 0.45, 0], "size": [0.7, 0.6, 0.36]} for x in (-0.38, 0.38)])


def magazine_table():
    return prop([lathe([[0, 0], [0.2, 0], [0.2, 0.015], [0.03, 0.04], [0.022, 0.07], [0.022, 0.38], [0, 0.38]], 0, 0, 0, CHROME), cyl(0.62, 0.03, 0, 0.38, 0, PAPER), cyl(0.625, 0.012, 0, 0.387, 0, YELLOW), hit(0.5, 0.41, 0.5, 0, 0, 0)])


def drum_light():
    """Nineteen seventy-four, hanging from the ceiling: its underside glows."""
    return prop([lathe([[0, 0], [0.47, 0], [0.5, 0.03], [0.5, 0.26], [0.47, 0.29], [0, 0.29]], 0, 0, 0, YELLOW, sides=40), cyl(0.9, 0.012, 0, -0.008, 0, GLOBE), lathe([[0.455, -0.012], [0.485, -0.012], [0.485, 0.004], [0.455, 0.004]], 0, 0, 0, FRAME, sides=40),
                 cyl(0.022, 0.42, 0, 0.29, 0, CHROME), cyl(0.12, 0.02, 0, 0.695, 0, CHROME)], merge=False)


def globes():
    """Three white globes on a chrome bar, over the cardio floor."""
    q = [bar([[-0.9, 0.42, 0], [0.9, 0.42, 0]], 0.014), cyl(0.022, 0.3, 0, 0.42, 0, CHROME), cyl(0.12, 0.02, 0, 0.7, 0, CHROME)]
    for x in (-0.8, 0, 0.8):
        q += [cyl(0.06, 0.06, x, 0.34, 0, CHROME), sph(0.34, 0.34, 0.34, x, 0.02, 0, GLOBE, sides=24)]
    return prop(q, merge=False)


def panel_light(long):
    """A long white panel in a chrome tray, over the track."""
    return prop([b(long, 0.05, 0.26, 0, 0, 0, FRAME, r=0.012), b(long - 0.08, 0.008, 0.18, 0, -0.005, 0, GLOBE)], merge=False)


# --- Track -------------------------------------------------------------------

def gantry():
    # On the track's own origin: posts, the clock over the line and nothing underfoot.
    q = [s(0.09, 2.98, 0.09, 0, 0, z, FRAME, r=0.02) for z in (13.12, 14.8)] + [b(0.11, 0.09, 1.78, 0, 2.95, 13.96, FRAME, r=0.02)]
    q += [b(0.18, 0.42, 1.5, 0, 2.51, 14.02, INK, r=0.03), b(0.186, 0.03, 1.5, 0, 2.48, 14.02, YELLOW, r=0.01)]
    q += [b(0.094, 0.13, 0.094, 0, 0.5 + i * 0.26, z, YELLOW, r=0.02) for z in (13.12, 14.8) for i in range(4)]
    return prop(q, script=G + "track")


def pace_box():
    return prop([lathe([[0, 0], [0.17, 0], [0.17, 0.02], [0.03, 0.05], [0.026, 0.08], [0.026, 0.8], [0, 0.8]], 0, 0, 0, CHROME), b(0.34, 0.44, 0.12, 0, 0.8, 0, FRAME, r=0.04), b(0.342, 0.05, 0.122, 0, 1.18 - 0.36, 0, YELLOW, r=0.02), hit(0.32, 1.2, 0.3, 0, 0, 0)], script=G + "pace_box")


def hurdles():
    # On the track's own origin: ten hurdles on the rail and the lever for them, all from the script.
    return prop([hit(0.3, 1.2, 0.2, 3.72, 0, 12.75)], script=G + "hurdles", moves=True)


def jump_seat():
    return prop([b(0.5, 0.05, 0.03, 0, 0.4, 0.015, CHROME, r=0.008)] + [b(0.03, 0.4, 0.03, x, 0.02, 0.015, CHROME, r=0.008) for x in (-0.2, 0.2)], script=G + "jump_seat")


def baton():
    return prop([lathe([[0, 0], [0.14, 0], [0.14, 0.02], [0.03, 0.05], [0.022, 0.08], [0.022, 0.92], [0.03, 0.96], [0, 0.96]], 0, 0, 0, CHROME), lathe([[0, 0], [0.03, 0], [0.034, 0.1], [0.024, 0.1], [0.02, 0.03], [0, 0.03]], 0, 0.955, 0, INK), hit(0.26, 1.0, 0.26, 0, 0, 0)], script=G + "baton")


def wall_baton():
    return prop([b(0.09, 0.2, 0.02, 0, 0.9, -0.05, CHROME, r=0.008), lathe([[0, 0], [0.03, 0], [0.034, 0.1], [0.024, 0.1], [0.02, 0.03], [0, 0.03]], 0, 0.955, 0, INK), b(0.03, 0.03, 0.05, 0, 0.95, -0.03, CHROME)], script=G + "baton")


def stopwatch_hook():
    return prop([b(0.12, 0.17, 0.012, 0, -0.07, -0.006, YELLOW, r=0.004), cyl(0.01, 0.03, 0, 0.045, 0.002, CHROME, turn=F90)], script=G + "stopwatch")


def telescope():
    return prop([lathe([[0, 0], [0.21, 0], [0.21, 0.025], [0.06, 0.07], [0.04, 0.12], [0.036, 1.18], [0.05, 1.2], [0.05, 1.27], [0, 1.27]], 0, 0, 0, FRAME), hit(0.34, 1.5, 0.34, 0, 0, 0)], script=G + "telescope")


def timekeeper():
    return prop([s(0.8, 0.03, 0.42, 0, 0.86, 0, PAPER, r=0.01), b(0.8, 0.02, 0.012, 0, 0.865, 0.21, YELLOW)] + [bar([[x, 0.86, -0.15], [x, 0.02, -0.17], [x, 0.02, 0.17], [x, 0.86, 0.15]], 0.014) for x in (-0.34, 0.34)] + [b(0.3, 0.2, 0.014, -0.2, 0.9, -0.17, PAPER, r=0.004), hit(0.8, 0.86, 0.4, 0, 0, 0)])


def view_plaque():
    return prop([lathe([[0, 0], [0.15, 0], [0.15, 0.02], [0.03, 0.05], [0.022, 0.08], [0.022, 0.86], [0, 0.86]], 0, 0, 0, CHROME), b(0.66, 0.03, 0.36, 0, 0.86, 0, FRAME, r=0.012, turn=[32, 0, 0]), hit(0.5, 0.9, 0.26, 0, 0, 0)])


def clipboard():
    return prop([b(0.25, 0.006, 0.34, 0, 0, 0, "#b07a45 r0.7", r=0.003), b(0.1, 0.014, 0.035, 0, 0.004, -0.15, CHROME, r=0.004)])


def frame(w, h, mat=CHROME):
    return prop([b(w, h, 0.012, 0, -h / 2, 0.006, PAPER)] + [b(w + 0.04, 0.022, 0.022, 0, y, 0.011, mat, r=0.006) for y in (-h / 2 - 0.011, h / 2 - 0.011)] + [b(0.022, h + 0.04, 0.022, x, -h / 2 - 0.02, 0.011, mat, r=0.006) for x in (-w / 2 - 0.009, w / 2 + 0.009)])


wprops("gym_training", {"gym_training_" + k: v for k, v in {
    "bench_press": bench_press(), "squat_rack": squat_rack(), "plate_tree": plate_tree(), "dumbbell_rack": dumbbell_rack(), "kettlebell_rack": kettlebell_rack(),
    "ball_rack": ball_rack(), "pulldown": pulldown(), "leg_press": leg_press(), "pull_up": pull_up(), "chalk_stand": chalk_stand(), "belt_machine": belt_machine(),
    "balance": balance(), "mirror": mirror(), "mat_yellow": mat(YELLOW), "mat_sky": mat(SKY), "mat_wide": mat(INK, 3.4, 2.5, YELLOW),
    "treadmill": treadmill(), "bike": bike(), "rower": rower(), "climber": climber(), "towels": towels(), "scale": scale(), "fountain": fountain(), "bell": bell(),
    "radio": radio(), "desk": desk(), "stool": stool(), "settee": settee(), "low_bench": low_bench(), "magazine_table": magazine_table(),
    "drum_light": drum_light(), "globes": globes(), "panel_light": panel_light(2.4), "gantry": gantry(), "pace_box": pace_box(), "hurdles": hurdles(), "jump_seat": jump_seat(),
    "baton": baton(), "wall_baton": wall_baton(), "stopwatch_hook": stopwatch_hook(), "telescope": telescope(), "timekeeper": timekeeper(), "view_plaque": view_plaque(),
    "clipboard": clipboard(), "frame_chart": frame(0.9, 0.7), "frame_poster": frame(0.62, 0.86),
}.items()}, apart=True)

A = "training_"


def T(id, kind, x, z, yaw=0, y=None, **k): return P(A + id, "gym_training_" + kind, x, z, yaw, y, **k)


def doc(id, text, x, z, yaw=0, y=None, standing=False, fixed=False):
    more = {"standing": True, "fixed": True} if standing else {}
    return P(A + id, "document", x, z, yaw, y, text="gym_training/" + text, **more)


def framed(id, kind, text, x, z, yaw, y):
    """A framed page on a wall, a little in front of its backing."""
    a = math.radians(yaw)
    return [T(id + "_frame", kind, x, z, yaw, y), doc(id, text, x + math.sin(a) * 0.014, z + math.cos(a) * 0.014, yaw, y, standing=True)]


WALL = 1.402 # The south face of the elevator's wall
weights = [
    # Behind the elevator's wall: mirror and dumbbells to the west, Tomi's corner to the east.
    T("mirror", "mirror", -4.35, WALL), T("dumbbells", "dumbbell_rack", -4.35, WALL + 0.3, stock="dumbbell"),
    T("desk", "desk", 3.0, WALL + 0.34), T("stool", "stool", 3.0, 2.3), T("radio", "radio", 2.62, WALL + 0.24, 12, y=0.755),
    T("clip_a", "clipboard", 3.0, 1.82, -8, y=0.755), doc("plan_a", "plan_strength", 3.0, 1.83, -8, y=0.764),
    *framed("chart", "frame_chart", "progress", -7.25, WALL, 0, 1.6),
    T("fountain", "fountain", 5.9, WALL), T("scale", "scale", 6.9, WALL + 0.34),
    P(A + "clock", "wall_clock", 6.4, WALL + 0.03, y=2.12),
    T("clip_bench", "clipboard", -4.9, 13.75, 80, y=0.45), doc("plan_b", "plan_member", -4.89, 13.75, 80, y=0.459),
    # Free weights, west of the aisle.
    T("bench", "bench_press", -3.9, 6.6), T("rack", "squat_rack", -3.9, 9.9, squat=True), T("tree", "plate_tree", -1.75, 8.1, 90), T("chalk", "chalk_stand", -1.75, 9.5),
    T("bells", "kettlebell_rack", -3.0, 13.1, stock="kettlebell"), T("bench_low", "low_bench", -4.9, 13.2, 90),
    # Machines, east of the aisle with their backs to the stairs.
    T("pulldown", "pulldown", 4.9, 6.7, -90), T("leg_press", "leg_press", 4.5, 9.3, -90, press=True), T("pull_up", "pull_up", 4.7, 12.2, -90),
    T("mat_wide", "mat_wide", 1.6, 11.6), T("balls", "ball_rack", 2.6, 9.4, -90, stock="ball"),
    T("belt", "belt_machine", 1.9, 14.05), T("towels", "towels", 2.3, 7.2, -90),
    # By the windows, looking back up the room.
    T("settee", "settee", -0.45, 14.35, 180), T("table", "magazine_table", -1.85, 14.1), P(A + "vantage", "magazine_vantage", -1.92, 14.05, 200, y=0.415), P(A + "supper", "magazine_slow_supper", -1.72, 14.25, 150, y=0.418),
    *[T(f"drum_{i}_{j}", "drum_light", x, z, y=3.04) for i, x in enumerate((-3.9, 0, 3.9)) for j, z in enumerate((3.6, 7.6, 11.6))],
]
cardio = [
    # Four treadmills face the track and the city. The last one still shows its last run.
    T("run_1", "treadmill", -5.9, 10.9, 180, left_running=True), *[T(f"run_{i + 2}", "treadmill", x, 10.9, 180) for i, x in enumerate((-4.5, -3.1, -1.7))],
    *[T(f"bike_{i + 1}", "bike", -6.95, z, 90) for i, z in enumerate((2.5, 3.8, 5.1))],
    *[T(f"row_{i + 1}", "rower", -6.4, z, 90) for i, z in enumerate((6.7, 8.1))],
    T("climber", "climber", 4.9, 9.7, -90), T("balance", "balance", 3.3, 6.9), T("mat_a", "mat_yellow", 1.9, 8.6), T("mat_b", "mat_sky", 3.2, 9.3),
    T("rail_seat", "settee", 7.35, 3.6, 90), T("rail_table", "magazine_table", 7.3, 4.95), P(A + "idle", "magazine_idle_hour", 7.25, 4.95, 70, y=0.415),
    T("fountain_up", "fountain", 6.95, WALL), T("bell", "bell", -2.55, WALL, y=1.6), P(A + "clock_up", "wall_clock", 6.95, WALL + 0.03, y=2.1),
    *framed("rules", "frame_poster", "track_rules", -4.6, WALL, 0, 1.62), *framed("wheel", "frame_poster", "rowing_ladder", -6.3, WALL, 0, 1.62), *framed("floors", "frame_poster", "floors_climbed", -5.45, WALL, 0, 1.62),
    T("wall_bench", "low_bench", 3.9, 1.75),
    *[T(f"globes_{i}_{j}", "globes", x, z, y=2.98) for i, x in enumerate((-4.6, 0, 4.2)) for j, z in enumerate((3.8, 8.6))],
]
track = [
    T("track", "gantry", 0, 0), T("pace", "pace_box", 1.35, 12.75, 180), T("hurdles", "hurdles", 0, 0), T("baton_near", "baton", -0.55, 12.8), T("baton_far", "wall_baton", 0, -14.75, y=0.0, has_baton=False),
    T("keeper", "timekeeper", 2.6, 12.55), T("watch", "stopwatch_hook", 2.4, 12.395, y=1.0),
    T("clip_track", "clipboard", 2.82, 12.55, 6, y=0.89), doc("lap_sheet", "lap_sheet", 2.82, 12.56, 6, y=0.899),
    T("telescope", "telescope", 4.6, 12.55, 180), T("plaque", "view_plaque", 5.55, 12.7), doc("plaque_words", "view_south", 5.55, 12.7, y=0.899),
    T("track_seats", "low_bench", -3.9, 12.75),
    *[T(f"jump_{n}", "jump_seat", x, z, yaw) for n, (x, z, yaw) in enumerate([(19.85, -4.5, -90), (19.85, 4.5, -90), (-19.85, -4.5, 90), (-19.85, 4.5, 90), (-3, -14.85, 0), (3, -14.85, 0)])],
    *[T(f"panel_n{i}", "panel_light", x, -14.1, y=3.69) for i, x in enumerate((-15.2, -9.1, -3.05, 3.05, 9.1, 15.2))],
    *[T(f"panel_s{i}", "panel_light", x, 14.1, y=3.69) for i, x in enumerate((-15.2, -9.1, -3.05, 3.05, 9.1, 15.2))],
    *[T(f"panel_{n}{i}", "panel_light", x, z, 90, y=3.69) for n, x in (("w", -19.1), ("e", 19.1)) for i, z in enumerate((-10.4, -5.2, 0, 5.2, 10.4))],
]
PROPS = up(1, *weights) + up(2, *cardio, *track)

WARM = "#ffe9c4"
LIGHTS = up(1,
    *[Lt(A + f"drum_{i}_{j}", x, z, 2.86, e=1.0, r=7.5, c=WARM, panel=False) for i, x in enumerate((-3.9, 0, 3.9)) for j, z in enumerate((3.6, 7.6, 11.6))],
    Lt(A + "west_door", -7.0, 3.9, 3.7, (0.9, 0.3), 0.55, 5), Lt(A + "east_door", 7.0, 3.9, 3.7, (0.9, 0.3), 0.55, 5), Lt(A + "windows", 0, 14.3, 3.7, (2.4, 0.2), 0.6, 6),
) + up(2,
    *[Lt(A + f"globes_{i}_{j}", x, z, 2.9, e=1.0, r=7.5, c=WARM, panel=False) for i, x in enumerate((-4.6, 0, 4.2)) for j, z in enumerate((3.8, 8.6))],
    *[Lt(A + f"track_n{i}", x, -14.1, 3.45, e=0.62, r=7, panel=False) for i, x in enumerate((-15.2, -9.1, -3.05, 3.05, 9.1, 15.2))],
    *[Lt(A + f"track_s{i}", x, 14.1, 3.45, e=0.62, r=7, panel=False) for i, x in enumerate((-15.2, -9.1, -3.05, 3.05, 9.1, 15.2))],
    *[Lt(A + f"track_{n}{i}", x, z, 3.45, e=0.62, r=7, panel=False) for n, x in (("w", -19.1), ("e", 19.1)) for i, z in enumerate((-10.4, -5.2, 0, 5.2, 10.4))],
)


def V(name, level, x, z, yaw, pitch=-6, y=1.67): return {"name": "gym_training_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [
    V("a_door", 19, 0, 2.2, 180), V("a_back", 19, 0.3, 13.4, 0), V("a_free", 19, -0.6, 5.2, 130, -12), V("a_machines", 19, 0.4, 5.2, 235, -10), V("b_corner", 19, 1.0, 5.0, 330, -8),
    V("b_dumbbells", 19, -3.2, 4.2, 25, -14), V("b_bench", 19, -2.6, 5.4, 140, -22), V("b_tree", 19, -0.6, 8.0, 95, -18), V("c_squat", 19, -2.9, 12.3, 25, -10), V("c_stack", 19, 3.2, 6.6, 270, -8), V("c_press", 19, 2.6, 8.0, 230, -14),
    V("c_floor", 19, 0.2, 9.2, 215, -18), V("d_windows", 19, 0.6, 11.2, 165, -14), V("d_things", 19, 4.6, 3.6, 10, -10),
    V("d_up", 20, 0, 3.2, 180), V("d_treadmills", 20, -3.6, 8.2, 165, -16), V("e_bikes", 20, -4.6, 3.6, 95, -16), V("e_rowers", 20, -4.9, 5.7, 120, -22), V("e_climb", 20, 2.7, 9.3, 265, -12), V("e_start", 20, -5.0, 14.1, 265, -12), V("f_keeper", 20, 2.4, 10.7, 190, -16),
    V("f_corner_track", 20, 14.5, 14.1, 268, -14), V("f_east", 20, 19.0, 10, 2, -14), V("f_north", 20, 7, -14.1, 90, -12), V("f_walls", 20, 0.4, 5.0, 25, -4),
]
