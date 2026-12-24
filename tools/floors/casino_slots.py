"""The slot hall on level 61: seven islands of one-armed bandits, the Comet, the big wheel and the change booth.

The measures of a machine here are the same as in game/props/casino/slots_bank.gd, which adds the glass, reels
and levers. The Comet's and the wheel's are shared with slots_giant.gd and slots_wheel.gd. Pictures come from tools/casino/slots_art.py.
"""
from casino_kit import *

PITCH = 0.78
ISLAND = PITCH * 4 + 0.08
PLINTH = 0.7
MIDNIGHT = "#16224a r0.4"
# Island, enamel, second color, stools, at. The first machine of each is numbered on from the last island's.
ISLANDS = [
    ("mule", TURQUOISE, CREAM, VINYL["red"], (-17.3, -4.3)),
    ("rabbit", CORAL, CREAM, VINYL["teal"], (-13.9, -4.3)),
    ("pete", TANGERINE, "#f2d59a r0.5", VINYL["teal"], (-10.5, -4.3)),
    ("atom", MIDNIGHT, TURQUOISE, VINYL["red"], (-17.3, 1.1)),
    ("moon", "#5a2560 r0.4", "#e9c0c8 r0.5", VINYL["cream"], (-13.9, 1.1)),
    ("mermaid", TEAL, "#f0b7a4 r0.5", VINYL["cream"], (-10.5, 1.1)),
    ("owl", "#2c2144 r0.4", GOLD, VINYL["red"], (-17.3, 6.5)),
]


def arch(w, h, rise, n=10):
    """A box with a rounded top."""
    return [[-w, 0], [w, 0]] + [[w * math.cos(math.pi * i / n), h - rise + rise * math.sin(math.pi * i / n)] for i in range(n + 1)]


def both(right):
    """An outline from its right half, listed from the bottom up."""
    return right + [[-x, y] for x, y in reversed(right)]


W, H = 0.28, 1.06
FACES = { # The front of each machine, seen from the player: half as wide as W, from the plinth up.
    "mule": arch(W, H, 0.12),
    "rabbit": both([[W, 0], [W, 0.92], [0.24, 1.0], [0.16, 1.0], [0.12, H]]),
    "pete": both([[W, 0], [W, 0.96], [0.2, 0.96], [0.2, 1.01], [0.11, 1.01], [0.11, H]]),
    "atom": both([[0.25, 0], [W, 0.2], [W, 0.7], [0.25, 0.98], [0.1, H]]),
    "moon": arch(W, H, 0.17, 14),
    "mermaid": both([[W, 0], [W, 0.9], [0.26, 0.98], [0.2, 0.965], [0.15, 1.03], [0.07, 1.01], [0.0001, H + 0.02]]),
    "owl": both([[W, 0], [W, 0.95], [W, H + 0.03], [0.15, 0.99]]),
}


def turned(parts):
    """The same parts for the machines on the back of an island."""
    out = []
    for q in parts:
        q = {**q, "at": [rn(-q["at"][0]), q["at"][1], rn(-q["at"][2])]}
        t = q.get("turn", [0, 0, 0])
        q["turn"] = [t[0], t[1] + 180, t[2]]
        out.append(q)
    return out


def stool(x, z, vinyl):
    return [lathe([[0.19, 0], [0.19, 0.015], [0.06, 0.05], [0.03, 0.09], [0.028, 0.5], [0.09, 0.54]], x, 0, z, CHROME, sides=14, solid=True),
            lathe([[0.16, 0], [0.18, 0.02], [0.18, 0.055], [0.15, 0.078], [0.0001, 0.085]], x, 0.54, z, vinyl, sides=16),
            lathe([[0.183, 0], [0.183, 0.016]], x, 0.555, z, CHROME, sides=16)]


def island(id, enamel, second, vinyl):
    side, seats = [], []
    for i in range(4):
        x = (i - 1.5) * PITCH
        face = FACES[id]
        side += [
            prism(face, 0.4, x, PLINTH, 0.21, enamel),
            prism([[a * 0.9, b_ * 0.965 + 0.012] for a, b_ in face], 0.03, x, PLINTH, 0.42, second),
            b(0.47, 0.29, 0.016, x, 1.36, 0.434, CHROME), b(0.46, 0.225, 0.016, x, 1.115, 0.434, CHROME), b(0.455, 0.235, 0.012, x, 0.8725, 0.434, CHROME),
            b(0.445, 0.204, 0.004, x, 1.126, 0.442, "#100c0c r0.6"),
            # The tray, with its mouth above it.
            b(0.16, 0.05, 0.006, x, 0.762, 0.434, "#100c0c r0.8"),
            b(0.35, 0.014, 0.15, x, 0.72, 0.495, CHROME), b(0.35, 0.05, 0.012, x, 0.72, 0.567, CHROME), b(0.012, 0.05, 0.14, x - 0.17, 0.72, 0.5, CHROME), b(0.012, 0.05, 0.14, x + 0.17, 0.72, 0.5, CHROME),
            cyl(0.05, 0.03, x, PLINTH + H - 0.005, 0.21, BRASS), # What the lamp sits on.
            b(0.6, 0.44, 0.012, x, 0.15, 0.488, enamel), starburst(0.13, 0.008, x, 0.24, 0.496, BRASS),
        ]
        side += stool(x, 0.93, vinyl)
    parts = [s(ISLAND, PLINTH - 0.1, 0.97, 0, 0.1, 0, WALNUT), b(ISLAND - 0.08, 0.1, 0.86, 0, 0, 0, INK), b(ISLAND + 0.03, 0.02, 1.0, 0, PLINTH - 0.015, 0, BRASS),
             b(ISLAND + 0.015, 0.018, 0.985, 0, 0.1, 0, BRASS), hit(ISLAND, 1.05, 0.86, 0, PLINTH, 0),
             # The ends, with a round sign on each, and the marquee on two posts.
             b(0.03, 1.02, 0.7, 1.585, PLINTH + 0.01, 0, second), b(0.03, 1.02, 0.7, -1.585, PLINTH + 0.01, 0, second),
             b(0.012, 0.67, 0.67, 1.604, 0.895, 0, BRASS), b(0.012, 0.67, 0.67, -1.604, 0.895, 0, BRASS),
             cyl(0.04, 0.5, -0.9, 1.66, 0, BRASS), cyl(0.04, 0.5, 0.9, 1.66, 0, BRASS),
             b(2.52, 0.8, 0.12, 0, 2.02, 0, enamel)]
    for i in range(8):
        x, back = (i % 4 - 1.5) * PITCH, i > 3
        seats.append({"at": [rn(-x if back else x), 0.62, -0.93 if back else 0.93], "yaw": 0 if back else 180, "size": [0.36, 0.64, 0.36]})
    first = 1 + 8 * [q[0] for q in ISLANDS].index(id)
    return prop(parts + side + turned(side), script="casino/slots_bank", seats=seats), first


def giant():
    """The Comet: a night-blue tower between two coral fins, with its tail over the top."""
    fin = [[0, 0], [0.34, 0], [0.34, 0.5], [0.2, 1.1], [0.16, 2.3], [0, 2.75]]
    parts = [s(2.1, 3.06, 0.8, 0, 0, 0.02, MIDNIGHT, 0.05), b(2.2, 0.12, 0.95, 0, 0, 0.02, INK), b(2.16, 0.03, 0.88, 0, 0.12, 0.02, BRASS), b(2.16, 0.04, 0.88, 0, 3.04, 0.02, BRASS),
             prism(fin, 0.5, 1.02, 0, -0.1, CORAL), prism([[-x, y] for x, y in fin], 0.5, -1.02, 0, -0.1, CORAL),
             prism([[x * 0.75, y * 0.93] for x, y in fin], 0.54, 1.02, 0.02, -0.1, TANGERINE), prism([[-x * 0.75, y * 0.93] for x, y in fin], 0.54, -1.02, 0.02, -0.1, TANGERINE),
             hit(0.3, 1.6, 0.5, 1.2, 0, -0.1), hit(0.3, 1.6, 0.5, -1.2, 0, -0.1),
             # Frames for the glass, the reels, the meter and the pays.
             b(1.9, 0.82, 0.04, 0, 2.11, 0.434, BRASS, 0.012), b(1.56, 0.74, 0.04, 0, 1.25, 0.436, CHROME, 0.012), b(1.5, 0.69, 0.01, 0, 1.275, 0.454, "#100c0c r0.6"),
             b(1.68, 0.29, 0.03, 0, 0.885, 0.44, BRASS, 0.01), b(1.58, 0.42, 0.03, 0, 0.45, 0.44, BRASS, 0.01),
             # The shelf of stop buttons, and the tray.
             b(1.62, 0.05, 0.2, 0, 1.18, 0.52, CORAL, 0.02), b(1.64, 0.012, 0.21, 0, 1.174, 0.52, BRASS),
             b(0.9, 0.12, 0.01, 0, 0.29, 0.425, "#100c0c r0.8"), b(1.1, 0.03, 0.26, 0, 0.2, 0.52, CHROME, 0.01), b(1.1, 0.12, 0.03, 0, 0.2, 0.65, CHROME, 0.012), b(0.03, 0.12, 0.26, 0.54, 0.2, 0.52, CHROME), b(0.03, 0.12, 0.26, -0.54, 0.2, 0.52, CHROME),
             # The comet on the roof: a head and three streaks.
             starburst(0.3, 0.06, -0.62, 3.02, 0.3, "#ffd68a g1.2"), prism([[0, -0.12], [0, 0.12], [1.5, 0.3]], 0.03, -0.55, 3.32, 0.27, CORAL), prism([[0, -0.1], [0, 0.03], [1.3, -0.02]], 0.03, -0.55, 3.28, 0.255, TURQUOISE),
             b(0.12, 0.16, 0.3, 1.1, 1.17, 0.1, BRASS, 0.02)]
    return prop(parts, script="casino/slots_giant")


def wheel():
    top = 0.93
    leg = lambda x: [tube([[x, 0, -0.36], [x * 0.2, 1.98, -0.4]], 0.035, WALNUT), cyl(0.12, 0.03, x, 0, -0.36, BRASS)]
    parts = [*leg(0.75), *leg(-0.75), tube([[0, 1.9, -0.4], [0, 3.17, -0.4]], 0.035, WALNUT), cyl(0.12, 0.12, 0, 1.92, -0.38, BRASS, turn=[90, 0, 0]),
             tube([[0, 3.15, -0.4], [0, 3.15, -0.22]], 0.02, BRASS), hit(2.1, 2.2, 0.14, 0, 0.9, -0.32),
             # The table in front, with the cloth on top.
             s(2.0, 0.05, 0.56, 0, top - 0.05, 0.36, WALNUT, 0.02), b(1.79, 0.008, 0.415, 0, top - 0.007, 0.36, BRASS, 0.003), s(1.86, 0.62, 0.4, 0, 0.26, 0.34, CORAL, 0.03), b(1.9, 0.02, 0.44, 0, 0.26, 0.34, BRASS), b(1.9, 0.02, 0.44, 0, 0.85, 0.34, BRASS)]
    for x in (-0.6, 0, 0.6):
        parts.append(starburst(0.17, 0.012, x, 0.39, 0.545, BRASS))
    for x in (-0.8, 0.8):
        for z in (0.2, 0.5):
            parts.append(tube([[x, 0.27, z], [x * 1.08, 0.03, z + (z - 0.35) * 0.35]], 0.018, WALNUT, sides=6))
    return prop(parts, script="casino/slots_wheel")


def booth():
    """A round-cornered kiosk with a brass grille, set against the south wall."""
    c = 1.07
    parts = [s(2.7, c - 0.05, 1.1, 0, 0, 0.1, WALNUT, 0.08), b(2.72, 0.1, 1.12, 0, 0, 0.1, INK), s(2.9, 0.05, 1.3, 0, c - 0.05, 0.12, "marble_green", 0.02), b(2.92, 0.02, 1.32, 0, c - 0.068, 0.12, BRASS),
             s(2.7, 0.5, 1.1, 0, 2.2, 0.1, TURQUOISE, 0.1), b(2.74, 0.025, 1.14, 0, 2.2, 0.1, BRASS), b(2.74, 0.025, 1.14, 0, 2.68, 0.1, BRASS), hit(2.6, 1.13, 0.8, 0, c, -0.02),
             b(2.5, 1.14, 0.03, 0, c, -0.42, WALNUT)]
    for x in (-0.88, 0, 0.88):
        parts += [b(0.7, 0.62, 0.012, x, 0.22, 0.655, CORAL), starburst(0.2, 0.01, x, 0.33, 0.664, BRASS)]
    for x in (-1.24, -0.42, 0.42, 1.24):
        parts.append(b(0.05, 1.14, 0.05, x, c, 0.42, BRASS))
    for i in range(27): # The grille, open in the middle where change is passed.
        x = -1.17 + i * 0.09
        low = c + (0.2 if abs(x) < 0.36 else 0.02)
        parts.append(b(0.01, 2.2 - low, 0.01, x, low, 0.42, BRASS))
    for y in (c + 0.2, c + 0.62, c + 0.98):
        parts.append(b(2.44, 0.014, 0.014, 0, y, 0.42, BRASS))
    parts += [b(0.5, 0.02, 0.24, 0, c, 0.48, CHROME, 0.006), b(2.3, 0.02, 0.2, 0, 1.55, -0.28, WALNUT)]
    dice = __import__("random").Random(5) # Rolls of coins on the shelf inside, in the colors of the banks' paper.
    for i in range(26):
        color = ["#c8452f r0.7", "#2fa39b r0.7", "#d9a441 r0.7", "#ecdcb6 r0.7"][i % 4]
        for j in range(dice.randint(1, 3)):
            parts.append(cyl(0.032, 0.09, -1.08 + i * 0.086, 1.57 + j * 0.091, -0.27, color))
    parts += [b(0.34, 0.2, 0.3, -0.7, c, -0.1, "#8a8f8a r0.5", 0.02), b(0.2, 0.05, 0.02, -0.7, c + 0.12, 0.052, INK), b(0.3, 0.12, 0.1, 0, 1.92, 0.4, CHROME, 0.02), b(0.24, 0.08, 0.012, 0, 1.94, 0.452, INK)]
    return prop(parts, script="casino/slots_booth")


def counter():
    parts = [s(0.62, 0.78, 0.5, 0, 0.12, 0, WALNUT, 0.03), b(0.56, 0.12, 0.44, 0, 0, 0, INK), b(0.66, 0.03, 0.54, 0, 0.9, 0, BRASS, 0.008), b(0.48, 0.5, 0.012, 0, 0.24, 0.25, TURQUOISE, 0.005), starburst(0.15, 0.01, 0, 0.35, 0.26, BRASS),
             s(0.46, 0.34, 0.4, 0, 0.93, 0, CREAM, 0.05), b(0.34, 0.13, 0.012, 0, 1.05, 0.196, INK, 0.005), b(0.37, 0.16, 0.008, 0, 1.035, 0.194, CHROME, 0.003),
             lathe([[0.12, 0], [0.165, 0.1], [0.19, 0.12], [0.18, 0.12], [0.155, 0.095], [0.15, 0.08]], 0, 1.27, 0, CHROME),
             tube([[0.2, 1.05, 0.05], [0.29, 1.05, 0.05], [0.31, 0.95, 0.08]], 0.018, CHROME), cyl(0.09, 0.08, 0.31, 0.93, 0.08, "#c8452f r0.7")]
    return prop(parts, script="casino/slots_counter")


def gum():
    glass = "glass"
    parts = [lathe([[0.17, 0], [0.17, 0.02], [0.05, 0.05], [0.03, 0.12], [0.03, 0.68], [0.1, 0.74]], 0, 0, 0, CHROME, solid=True, sides=18), lathe([[0.13, 0], [0.14, 0.06], [0.12, 0.26], [0.1, 0.3]], 0, 0.74, 0, CORAL, solid=True, sides=20),
             b(0.13, 0.15, 0.05, 0, 0.85, 0.1, CHROME, 0.01), b(0.07, 0.05, 0.05, 0, 0.765, 0.13, CHROME, 0.008), b(0.05, 0.03, 0.004, 0, 0.775, 0.156, INK),
             lathe([[0.09, 0.0], [0.145, 0.06], [0.165, 0.14], [0.145, 0.225], [0.09, 0.28]], 0, 1.035, 0, glass, sides=20, solid=True), lathe([[0.1, 0], [0.105, 0.03], [0.06, 0.07], [0.0001, 0.085]], 0, 1.31, 0, CORAL, sides=20), cyl(0.03, 0.04, 0, 1.39, 0, BRASS)]
    return prop(parts, script="casino/slots_vendor", merge=False)


def prizes():
    parts = [s(0.62, 0.62, 0.36, 0, 0.12, 0, TURQUOISE, 0.04), s(0.62, 0.78, 0.36, 0, 0.74, 0, CORAL, 0.04), b(0.56, 0.12, 0.3, 0, 0, 0, INK), b(0.64, 0.02, 0.38, 0, 0.74, 0, CHROME),
             b(0.5, 0.42, 0.012, 0, 1.02, 0.18, CHROME, 0.005), b(0.46, 0.38, 0.008, 0, 1.04, 0.184, CREAM), b(0.12, 0.12, 0.05, 0, 0.8, 0.185, CHROME, 0.01), b(0.3, 0.14, 0.02, 0, 0.5, 0.18, CHROME, 0.01), b(0.24, 0.09, 0.012, 0, 0.52, 0.186, INK)]
    dice = __import__("random").Random(8) # Capsules behind the window.
    for i in range(5):
        for j in range(4):
            parts.append(sph(0.075, 0.075, 0.05, (i - 2) * 0.086, 1.05 + j * 0.088, 0.19, dice.choice(["#d02f3a r0.25", "#2fa39b r0.25", "#f0b83c r0.25", "#7a3a8a r0.25"]), sides=10))
    return prop(parts, script="casino/slots_vendor")


def ash():
    return prop([lathe([[0.15, 0], [0.15, 0.015], [0.06, 0.04], [0.035, 0.09], [0.03, 0.4], [0.06, 0.44]], 0, 0, 0, BRASS, sides=18, solid=True), lathe([[0.06, 0], [0.115, 0.05], [0.12, 0.17], [0.112, 0.175]], 0, 0.44, 0, WALNUT, sides=20),
                 lathe([[0.121, 0], [0.121, 0.015]], 0, 0.6, 0, BRASS, sides=20)], script="casino/slots_ash", merge=True)


def board():
    return prop([b(2.06, 1.06, 0.05, 0, 0, 0.025, GOLD, 0.02), b(1.98, 0.98, 0.03, 0, 0.04, 0.045, "#7c1e26 r0.4", 0.012), b(1.3, 0.36, 0.006, 0, 0.38, 0.061, INK)], script="casino/slots_board", merge=True)


def prize():
    """The round platform for the prize car, with a button on a post."""
    parts = [lathe([[3.0, 0], [3.0, 0.03], [2.96, 0.09], [2.98, 0.12], [2.84, 0.12]], 0, 0, 0, BRASS, sides=64),
             cyl(0.26, 0.03, 2.35, 0, 2.35, BRASS), cyl(0.05, 0.98, 2.35, 0.02, 2.35, BRASS), b(0.16, 0.08, 0.16, 2.35, 0.99, 2.35, CORAL, 0.02), hit(0.1, 1.05, 0.1, 2.35, 0, 2.35)]
    for i in range(6): # A low step all the way around.
        parts.append(b(3.0, 0.12, 5.2, 0, 0, 0, "none", turn=[0, i * 30, 0], solid=True))
    return prop(parts, script="casino/slots_prize")


def burst():
    """A starburst for a wall, two metres across."""
    return prop([starburst(1.0, 0.03, 0, 0, 0.02, BRASS, 16, 0.2), starburst(0.72, 0.03, 0, 0.28, 0.045, CORAL, 12, 0.3), starburst(0.34, 0.03, 0, 0.66, 0.07, "#ffd68a g1.0", 8, 0.35)])


def cactus(x, z, h, r, y=0.42):
    """A ribbed column with a round top."""
    g = "#3f7a48 r0.8"
    return [lathe([[r * 0.8, 0], [r, h * 0.3], [r, h * 0.8], [r * 0.75, h * 0.94], [0.0001, h]], x, y, z, g, sides=9)]


def garden():
    """A desert garden with a bench all around it, under the comet."""
    big = lambda pts, y, m, **k: lathe(pts, 0, y, 0, m, sides=40, **k)
    parts = [big([[0.92, 0], [0.92, 0.4], [0.86, 0.46], [0.8, 0.46]], 0, TERRAZZO), big([[0.83, 0], [0.4, 0.05], [0.0001, 0.07]], 0.38, "#c9935a r0.95"),
             big([[0.925, 0], [0.925, 0.03]], 0.4, BRASS), big([[0.94, 0], [1.3, 0], [1.38, 0.03], [1.38, 0.085], [1.32, 0.11], [0.96, 0.11]], 0.33, VINYL["red"]), big([[0.94, 0], [1.36, 0.0], [1.36, 0.035]], 0.3, BRASS)]
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        parts.append(tube([[1.2 * math.cos(a), 0.3, 1.2 * math.sin(a)], [1.29 * math.cos(a), 0.01, 1.29 * math.sin(a)]], 0.016, WALNUT, sides=6))
    for i in range(8): # Something solid under a round bench.
        parts.append(b(0.76, 0.42, 2.5, 0, 0, 0, "none", turn=[0, i * 22.5, 0], solid=True))
    parts += cactus(0.05, -0.05, 1.05, 0.11) + cactus(-0.42, 0.2, 0.5, 0.085) + cactus(0.45, -0.3, 0.7, 0.09) + cactus(0.3, 0.45, 0.32, 0.1) + cactus(-0.25, -0.5, 0.42, 0.075)
    g = "#3f7a48 r0.8"
    parts += [tube([[0.14, 0.86, -0.05], [0.3, 0.88, -0.05], [0.34, 0.98, -0.05], [0.34, 1.24, -0.05]], 0.055, g, sides=8), tube([[-0.04, 1.0, -0.05], [-0.18, 1.02, -0.05], [-0.22, 1.1, -0.05], [-0.22, 1.32, -0.05]], 0.05, g, sides=8)]
    for x, z, r in ((-0.05, 0.42, 0.13), (-0.55, -0.18, 0.11), (0.58, 0.12, 0.1)): # Barrel cacti with a flower on top.
        parts += [sph(2 * r, 1.7 * r, 2 * r, x, 0.42, z, "#5b8a4a r0.8", sides=12), sph(0.05, 0.03, 0.05, x, 0.42 + 1.66 * r, z, "#e8567a r0.6", sides=8)]
    for k, (x, z) in enumerate(((0.12, 0.62), (-0.62, 0.42), (0.62, -0.05), (-0.02, -0.68))): # Agaves.
        for i in range(9):
            a = math.tau * i / 9 + k
            parts.append(tube([[x, 0.42, z], [x + 0.09 * math.cos(a), 0.52, z + 0.09 * math.sin(a)], [x + 0.17 * math.cos(a), 0.56, z + 0.17 * math.sin(a)]], 0.012, "#7fae8c r0.8", sides=4))
    for x, z, w in ((0.36, 0.18, 0.16), (-0.3, 0.6, 0.12), (-0.58, 0.12, 0.13), (0.2, -0.55, 0.15)):
        parts.append(sph(w, w * 0.6, w * 0.8, x, 0.41, z, "#a8704a r0.95", sides=8))
    seats = [{"at": [rn(1.16 * math.sin(a)), 0.44, rn(1.16 * math.cos(a))], "yaw": rn(math.degrees(a)), "size": [0.5, 0.5, 0.5]} for a in (math.tau * (i + 0.5) / 8 for i in range(8))]
    return prop(parts, seats=seats)


PROPS = {f"casino_slots_{id}": island(id, *colors)[0] for id, *colors, _ in ISLANDS}
PROPS |= {"casino_slots_giant": giant(), "casino_slots_wheel": wheel(), "casino_slots_booth": booth(), "casino_slots_counter": counter(), "casino_slots_gum": gum(),
          "casino_slots_prizes": prizes(), "casino_slots_ash": ash(), "casino_slots_board": board(), "casino_slots_prize": prize(), "casino_slots_burst": burst(), "casino_slots_garden": garden()}


def place():
    props = []
    for id, *colors, (x, z) in ISLANDS:
        kept = {"seat_kept": 7} if id == "rabbit" else {}
        props.append(P(f"slots_{id}", f"casino_slots_{id}", x, z, 90, theme=id, first_number=island(id, *colors)[1], **kept))
    props += [
        P("slots_comet", "casino_slots_giant", -14, -14.05),
        P("slots_wheel", "casino_slots_wheel", 0, 14.4, 180),
        sign("slots_wheel_sign", 0, 14.83, 180, 3.22, "THE BIG WHEEL", 2.6, 0.42, chase=2.0),
        P("slots_garden", "casino_slots_garden", 0, 7.6),
        P("slots_booth", "casino_slots_booth", -13.6, 14.05, 180),
        sign("slots_change_sign", -13.6, 13.34, 180, 2.24, "CHANGE", 1.5, 0.42, chase=2.0),
        P("slots_card", "document", -13.2, 13.4, 184, 1.071, text="casino_slots/how_to"),
        P("slots_counting", "casino_slots_counter", -16.1, 14.5, 180), sign("slots_counting_sign", -16.1, 14.83, 180, 1.75, "COINS COUNTED", 1.3, 0.36, small="WHILE YOU SMILE", style="plain", board="#12595c r0.4"),
        P("slots_gum", "casino_slots_gum", -11.2, 14.55, 180), P("slots_prizes", "casino_slots_prizes", -10.5, 14.6, 180, sells="prizes"), P("slots_gum_2", "casino_slots_gum", -9.8, 14.55, 180),
        sign("slots_prizes_sign", -10.5, 14.83, 180, 1.7, "PRIZES", 0.9, 0.3, style="neon"),
        P("slots_board", "casino_slots_board", -19.84, 10.8, 90, 1.5),
        sign("slots_hall_sign", -8.25, 4.1, 90, 2.85, "SLOTS", 1.9, 0.6, both_sides=True, chase=3.0),
        P("slots_prize", "casino_slots_prize", -11.3, 9.2, 90),
        P("slots_car", "garage_car", -11.3, 9.2, 62, 0.12, model="fins", paint="c8452f", second="ecdcb6", dust=0.0, rust=0.0, plate="COMET 62", glove="An owner's manual, a map of the desert, and one glove."),
        sign("slots_car_sign", -11.3, 9.2, 90, 2.62, "WIN THIS CAR", 2.6, 0.72, small="THREE COMETS ON THE COMET TAKES IT", both_sides=True, chase=4.0),
        P("slots_burst_1", "casino_slots_burst", -17.7, -14.84, 0, 1.0), P("slots_burst_2", "casino_slots_burst", -10.3, -14.84, 0, 1.0),
        P("slots_ash_1", "casino_slots_ash", -19.55, -1.6), P("slots_ash_2", "casino_slots_ash", -15.6, -1.55), P("slots_ash_3", "casino_slots_ash", -12.2, -1.55),
        P("slots_ash_4", "casino_slots_ash", -17.3, 3.8), P("slots_ash_5", "casino_slots_ash", -12.2, 3.8), P("slots_ash_6", "casino_slots_ash", -11.9, -13.9), P("slots_ash_7", "casino_slots_ash", 1.75, 6.4),
        P("slots_log", "document", -16.42, 14.45, 170, 0.931, text="casino_slots/mechanic"),
        P("slots_ivy_note", "document", -15.62, -1.42, 100, 0.02, text="casino_slots/ivy"),
    ]
    glow = lambda id, x, z, e=1.1, r=6.5, c=WARM, y=3.4: Lt(f"slots_{id}", x, z, y, (0.25, 0.25), e, r, c, panel=False)
    lights = [glow("comet_light", -14, -11.6, 1.4, 7, WARM), glow("north_east", -10, -9.2, 0.9, 6, ROSE), glow("aisle_1", -15.6, -4.3), glow("aisle_2", -12.2, -4.3), glow("aisle_3", -15.6, 1.4), glow("aisle_4", -12.2, 1.4),
              glow("south_west", -15.4, 10.6, 1.2, 7), glow("car_light", -9.6, 7.4, 1.5, 6.5), glow("booth_light", -12.4, 12.2, 1.2, 5), glow("wheel_light", 0, 13.2, 1.3, 5), glow("garden_light", 0, 7.6, 0.8, 6, WARM, 3.5)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "hall", "level": 61, "at": [-7.4, 1.67, 9.5], "yaw": 55, "pitch": 0},
    {"name": "aisle", "level": 61, "at": [-15.6, 1.67, 9.6], "yaw": -4, "pitch": -2},
    {"name": "comet", "level": 61, "at": [-13.2, 1.67, -9.6], "yaw": 8, "pitch": 2},
    {"name": "stool", "level": 61, "at": [-12.35, 1.5, -5.2], "yaw": 62, "pitch": -10},
    {"name": "machine", "fov": 66, "level": 61, "at": [-12.2, 1.6, -4.3], "yaw": 0, "pitch": 0, "station": "Generated/Props/SlotsRabbit/Machine10", "use": True},
    {"name": "kept", "level": 61, "at": [-15.5, 1.6, -3.1], "yaw": -90, "pitch": -8},
    {"name": "giant", "fov": 66, "level": 61, "at": [-14, 1.67, -11], "yaw": 0, "pitch": 0, "station": "Generated/Props/SlotsComet/Station", "use": True},
    {"name": "wheel", "level": 61, "at": [1.6, 1.67, 11.0], "yaw": 155, "pitch": 0},
    {"name": "wheel_play", "fov": 64, "level": 61, "at": [0, 1.67, 13.3], "yaw": 0, "pitch": 0, "station": "Generated/Props/SlotsWheel/Station", "use": True},
    {"name": "booth", "level": 61, "at": [-13.2, 1.67, 10.6], "yaw": 176, "pitch": -5},
    {"name": "garden", "level": 61, "at": [-3.4, 1.67, 3.6], "yaw": 215, "pitch": -12},
    {"name": "car", "level": 61, "at": [-6.6, 1.67, 12.6], "yaw": 52, "pitch": -6},
    {"name": "paying", "fov": 66, "level": 61, "at": [-12.2, 1.6, -4.3], "yaw": 0, "pitch": 0, "station": "Generated/Props/SlotsMoon/Machine33", "use": True, "call": ["_drop_coins", 0, 40]},
    {"name": "wheel_close", "fov": 64, "level": 61, "at": [0, 2.42, 13.45], "yaw": 180, "pitch": 6.8},
    {"name": "board", "level": 61, "at": [-15.4, 1.67, 11.0], "yaw": 95, "pitch": 2},
]
