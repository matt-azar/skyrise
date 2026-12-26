"""Three amusements for the quiet decks: the flea circus on 36, the electric eel on 37 and the
target kite on 38. Added after the floor was baked, so every prop here has `moves` and nothing
is part of the baked light. What moves is in game/props/pier/play_*.gd.
"""
from pier_kit import *

OAK, BRASS, STEEL = "#5f4429 r0.7", "#a8874a r0.4 m0.75", "#6d6f6c r0.5 m0.7"
SAWDUST, VELVET = "#b39a63 r1", "#6e2a26 r0.95"


def turned_leg(x, z, tall, lean=0):
    return lathe([[0.02, 0], [0.028, 0.03], [0.018, 0.07], [0.03, tall * 0.35], [0.034, tall * 0.5], [0.02, tall * 0.56], [0.032, tall * 0.62], [0.028, tall]], x, 0, z, OAK, sides=12)


# --- 36: a flea circus in a showman's case, stood open on its table

def fleas():
    top = 0.9
    parts = [
        s(1.16, 0.045, 0.6, 0, top - 0.045, 0, OAK, r=0.012), b(1.04, 0.1, 0.48, 0, top - 0.145, 0, CAR["coral"]),
        *[turned_leg(x, z, top - 0.14) for x in (-0.5, 0.5) for z in (-0.23, 0.23)],
        tube([[-0.5, 0.22, 0], [0.5, 0.22, 0]], 0.014, OAK), *[tube([[x, 0.22, -0.23], [x, 0.22, 0.23]], 0.014, OAK) for x in (-0.5, 0.5)],
        *scallops(1.1, 0.68, 0.262, [CORAL, CREAM], drop=0.09, wide=0.11),
        # The case: a floor, its sides, and the lid stood up behind as the scene
        b(1.02, 0.03, 0.46, 0, top, -0.02, NAVY), b(0.98, 0.012, 0.45, 0, top + 0.026, -0.024, SAWDUST),
        *[b(0.018, 0.1, 0.48, x, top, -0.02, CAR["teal"]) for x in (-0.515, 0.515)],
        b(1.05, 0.07, 0.018, 0, top, 0.215, CAR["teal"]), b(1.05, 0.62, 0.02, 0, top, -0.262, CAR["teal"]),
        b(0.97, 0.55, 0.006, 0, top + 0.035, -0.248, "#2c4560 r0.9"),
        # The arch over the stage, and curtains tied back
        b(1.09, 0.13, 0.03, 0, top + 0.55, -0.235, CORAL, r=0.01), *[b(0.06, 0.6, 0.035, x, top, -0.232, CREAM, r=0.01) for x in (-0.515, 0.515)],
        *[sph(0.055, 0.055, 0.055, x, top + 0.68, -0.235, BRASS, sides=12) for x in (-0.515, 0, 0.515)],
        *[lathe([[0.02, 0], [0.034, 0.05], [0.012, 0.2], [0.03, 0.34], [0.055, 0.49], [0.06, 0.5]], x, top + 0.04, -0.215, VELVET, sides=10) for x in (-0.455, -0.41, 0.41, 0.455)],
        *[lathe([[0.012, 0], [0.02, 0.008], [0.012, 0.016]], x, top + 0.232, -0.2, BRASS, sides=10) for x in (-0.432, 0.432)],
        *[lathe([[0.024, 0], [0.024, 0.03], [0.0, 0.05]], x, top, 0.215, BRASS, sides=10) for x in (-0.51, 0.51)],
        *[cyl(0.03, 0.02, x, top + 0.03, 0.19, "#c9a05a r0.5 m0.3") for x in (-0.4, -0.2, 0, 0.2, 0.4)], # Footlights' tin cups
        # Painted hills and a moon behind the ring
        prism([[-0.48, 0], [-0.48, 0.12], [-0.3, 0.17], [-0.12, 0.09], [0.08, 0.14], [0.26, 0.1], [0.48, 0.18], [0.48, 0]], 0.004, 0, top + 0.036, -0.243, "#3f6b62 r0.95"),
        prism([[-0.48, 0], [-0.48, 0.05], [-0.2, 0.08], [0.1, 0.05], [0.3, 0.075], [0.48, 0.04], [0.48, 0]], 0.004, 0, top + 0.036, -0.238, "#6c7f4c r0.95"),
        cyl(0.075, 0.004, 0.33, top + 0.4, -0.243, "#d8c996 r0.9", turn=[90, 0, 0]),
        # Something solid behind the stage
        hit(1.1, 0.68, 0.05, 0, top, -0.25),
        # Steps for a small visitor, pushed under
        b(0.36, 0.03, 0.2, -0.24, 0.16, 0.05, WOOD, r=0.006), *[b(0.02, 0.16, 0.18, x, 0, 0.05, WOOD) for x in (-0.4, -0.08)],
    ]
    return prop(parts, script="pier/play_fleas", moves=True)


# --- 37: the electric eel. The wire and the eel painted behind it are made by the script,
# --- which knows the way the ring has to go

def eel():
    w = 1.9
    parts = [
        s(w, 0.84, 0.36, 0, 0.06, 0, WALL["navy"]), b(w + 0.06, 0.07, 0.4, 0, 0, 0, DARK), s(w + 0.08, 0.05, 0.44, 0, 0.9, 0, OAK, r=0.014),
        b(w, 0.03, 0.012, 0, 0.8, 0.183, BRASS), b(w, 0.03, 0.012, 0, 0.1, 0.183, BRASS),
        s(w, 0.94, 0.035, 0, 0.95, -0.17, "#1b3648 r0.85"),
        *[b(0.06, 1.0, 0.06, x, 0.95, -0.165, CREAM, r=0.012) for x in (-w / 2, w / 2)],
        *[sph(0.09, 0.09, 0.09, x, 1.95, -0.165, BRASS, sides=12) for x in (-w / 2, w / 2)],
        b(w + 0.12, 0.05, 0.09, 0, 1.89, -0.165, OAK, r=0.012),
        # Waves cut from board along the bottom, and weed
        *[prism([[-0.12, 0], *[[-0.12 + 0.24 * i / 8, 0.07 + 0.03 * math.cos(math.pi * 2 * i / 8)] for i in range(9)], [0.12, 0]], 0.01, -0.84 + 0.24 * i, 0.95, -0.1 + 0.03 * (i % 2), TEAL if i % 2 else "#35615e r0.8") for i in range(8)],
        *[tube([[0, 0, 0], [0.02 * k, 0.1, 0], [-0.015 * k, 0.2, 0], [0.02 * k, 0.29, 0]], 0.009, "#4e6b3f r0.9", x, 0.95, -0.14, sides=5) for x, k in ((-0.66, 1), (-0.52, 1), (0.05, -1), (0.42, 1), (0.5, 1))],
        # The works: a coil in the open, with its terminals
        cyl(0.13, 0.3, 0, 0.42, 0.13, "#6e3a22 r0.45 m0.5", turn=[0, 0, 90]), *[cyl(0.17, 0.02, x, 0.49, 0.13, OAK, turn=[0, 0, 90]) for x in (-0.16, 0.16)],
        b(0.56, 0.36, 0.01, 0, 0.36, 0.179, DARK), *[b(0.6, 0.02, 0.02, 0, y, 0.19, BRASS) for y in (0.35, 0.71)], *[b(0.02, 0.38, 0.02, x, 0.35, 0.19, BRASS) for x in (-0.29, 0.29)],
        *[cyl(0.03, 0.05, x, 0.62, 0.16, BRASS) for x in (-0.16, 0.16)],
        *[tube([[x, 0.66, 0.16], [x * 1.3, 0.7, 0.14], [x * 1.5, 0.78, 0.05]], 0.006, "#8a3a2a r0.8", sides=5) for x in (-0.16, 0.16)],
        *bulbs(-w / 2 + 0.1, w / 2 - 0.1, 1.93, -0.12, 0.12),
    ]
    return prop(parts, script="pier/play_eel", moves=True)


# --- 38: the target kite. The fan hangs outside the rail and blows it out over the coaster

def kite():
    parts = [
        lathe([[0.17, 0], [0.17, 0.03], [0.1, 0.06], [0.055, 0.14], [0.045, 0.5], [0.05, 0.74], [0.085, 0.8], [0.09, 0.83]], 0, 0, 0, CAR["teal"], sides=20),
        hit(0.2, 0.95, 0.2, 0, 0, 0), b(0.44, 0.04, 0.24, 0, 0.83, 0, OAK, r=0.012, turn=[0, 0, 0]),
        # The reel both lines run from
        *[cyl(0.17, 0.012, x, 0.9, -0.02, OAK, turn=[0, 0, 90]) for x in (-0.12, 0.0, 0.12)], cyl(0.12, 0.23, 0, 0.87, -0.02, "#c9bd9a r0.9", turn=[0, 0, 90]),
        *[b(0.02, 0.17, 0.08, x, 0.86, -0.02, BRASS, r=0.005) for x in (-0.145, 0.145)],
        tube([[0.15, 0.985, -0.02], [0.19, 0.985, -0.02], [0.19, 0.93, 0.03], [0.23, 0.93, 0.03]], 0.008, BRASS),
        # An arm over the rail, for the fan
        tube([[0.0, 0.78, -0.04], [0.6, 0.86, -0.18], [1.25, 1.16, -0.42], [1.4, 1.3, -0.72]], 0.026, CAR["teal"], sides=10),
        tube([[-0.0, 0.78, -0.04], [-0.35, 0.95, -0.2], [-0.68, 1.3, -0.46], [-0.72, 1.34, -0.68]], 0.014, CAR["teal"], sides=8),
        # The fan's guard: hoops and wires, open in front of the blades
        *[tube([[1.4 + r * math.cos(a), 1.42 + r * math.sin(a), z] for a in [math.tau * i / 28 for i in range(29)]], t, m, sides=6)
          for r, z, t, m in ((0.44, -0.66, 0.012, CAR["cream"]), (0.44, -0.9, 0.012, CAR["cream"]), (0.3, -0.62, 0.005, STEEL), (0.16, -0.605, 0.005, STEEL), (0.3, -0.94, 0.005, STEEL), (0.16, -0.955, 0.005, STEEL))],
        *[tube([[1.4 + 0.08 * math.cos(a), 1.42 + 0.08 * math.sin(a), -0.6], [1.4 + 0.3 * math.cos(a), 1.42 + 0.3 * math.sin(a), -0.62], [1.4 + 0.44 * math.cos(a), 1.42 + 0.44 * math.sin(a), -0.66], [1.4 + 0.44 * math.cos(a), 1.42 + 0.44 * math.sin(a), -0.9],
                 [1.4 + 0.3 * math.cos(a), 1.42 + 0.3 * math.sin(a), -0.94], [1.4 + 0.08 * math.cos(a), 1.42 + 0.08 * math.sin(a), -0.96]], 0.005, STEEL, sides=5) for a in [math.tau * i / 12 for i in range(12)]],
        cyl(0.2, 0.2, 1.4, 1.32, -0.7, CAR["coral"], turn=[90, 0, 0]), cyl(0.17, 0.015, 1.4, 1.4125, -0.962, BRASS, turn=[90, 0, 0]),
    ]
    return prop(parts, script="pier/play_kite", moves=True)


PROPS = {"pier_play_fleas": fleas(), "pier_play_eel": eel(), "pier_play_kite": kite()}


def place():
    return {"props": [
        *on(1, P("play_fleas", "pier_play_fleas", -6.15, 8.6, -90)),
        *on(2, P("play_eel", "pier_play_eel", -10.02, -1.6, 90)),
        *on(3, P("play_kite", "pier_play_kite", -9.98, 4.2, 90)),
    ]}


VIEWS = [
    {"name": "fleas", "level": 36, "at": [-7.7, 1.67, 9.3], "yaw": -68, "pitch": -14},
    {"name": "fleas_use", "level": 36, "station": "Generated/Props/PlayFleas/Station", "use": True, "at": [-7.4, 1.67, 8.6], "yaw": -90, "pitch": 0},
    {"name": "eel", "level": 37, "at": [-8.5, 1.67, -0.4], "yaw": 55, "pitch": -8},
    {"name": "eel_use", "level": 37, "station": "Generated/Props/PlayEel/Station", "use": True, "at": [-8.9, 1.67, -1.6], "yaw": 90, "pitch": 0},
    {"name": "kite", "level": 38, "at": [-8.4, 1.67, 5.9], "yaw": 62, "pitch": 4},
    {"name": "kite_use", "level": 38, "station": "Generated/Props/PlayKite/Station", "use": True, "call": ["show_off"], "at": [-9.3, 1.67, 4.2], "yaw": 90, "pitch": 0},
]
