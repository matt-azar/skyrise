"""The gallery round the stairwell, and the builders' plank bridge that leads to it."""
import math

from floor_kit import *

WOOD, IRON, BRASS, PLUM, BLACK, BOARDS = "haunted_wood", "haunted_iron", "haunted_brass", "haunted_velvet_plum", "haunted_velvet_black", "haunted_boards"
F = "haunted/front/"
POLE = "#6d6250 r0.9"
LEG = [[0, 0], [0.018, 0], [0.028, 0.03], [0.016, 0.07], [0.034, 0.2], [0.03, 0.24], [0, 0.24]]


def settee():
    """A little double-ended sofa in worn velvet."""
    w, g = 1.4, "haunted_velvet_green"
    parts = [b(w, 0.07, 0.56, 0, 0.24, 0, WOOD, r=0.015), b(w - 0.1, 0.13, 0.52, 0, 0.3, 0.01, g, r=0.055)]
    parts += [lathe(LEG, x, 0, z, WOOD, sides=12) for x in (-0.6, 0.6) for z in (-0.2, 0.2)]
    parts.append(prism([[-0.68, 0], [0.68, 0], [0.7, 0.3], [0.52, 0.44], [0.3, 0.42], [0.12, 0.52], [0, 0.55], [-0.12, 0.52], [-0.3, 0.42], [-0.52, 0.44], [-0.7, 0.3]], 0.05, 0, 0.36, -0.25, WOOD))
    parts.append(prism([[-0.62, 0.06], [0.62, 0.06], [0.63, 0.29], [0.5, 0.38], [0.3, 0.36], [0.1, 0.45], [0, 0.47], [-0.1, 0.45], [-0.3, 0.36], [-0.5, 0.38], [-0.63, 0.29]], 0.1, 0, 0.36, -0.235, g))
    parts += [sph(0.022, 0.022, 0.012, x, 0.36 + y, -0.183, WOOD, sides=8) for x, y in ((-0.45, 0.24), (-0.22, 0.24), (0, 0.27), (0.22, 0.24), (0.45, 0.24), (-0.33, 0.13), (-0.11, 0.13), (0.11, 0.13), (0.33, 0.13))]
    for s_ in (-1, 1):
        parts += [tube([[s_ * 0.66, 0.68, -0.24], [s_ * 0.7, 0.62, -0.05], [s_ * 0.7, 0.58, 0.16], [s_ * 0.68, 0.5, 0.24], [s_ * 0.68, 0.3, 0.24]], 0.024, WOOD), b(0.07, 0.05, 0.3, s_ * 0.695, 0.6, 0.0, g, r=0.024)]
    parts += [hit(w, 0.44, 0.54, 0, 0, 0), hit(w, 0.85, 0.08, 0, 0, -0.24)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.44, 0.02], "size": [0.65, 1.0, 0.6]} for x in (-0.33, 0.33)])


def cradle():
    """The rocking part is a model of its own so the script can tip it: see front_cradle.gd."""
    return [hit(0.5, 0.6, 0.9, 0, 0, 0)]


def bust():
    h = 1.08
    return [b(0.36, 0.08, 0.36, 0, 0, 0, "stone_dark"), lathe([[0, 0], [0.15, 0], [0.13, 0.05], [0.115, 0.1], [0.1, h - 0.28], [0.13, h - 0.2], [0.15, h - 0.14], [0, h - 0.14]], 0, 0.08, 0, "stone_dark", sides=20), b(0.33, 0.06, 0.33, 0, h - 0.06, 0, "stone_dark"), hit(0.36, h + 0.45, 0.36, 0, 0, 0)]


def windlass():
    parts = [lathe([[0, 0], [0.14, 0], [0.14, 0.02], [0.05, 0.05], [0.035, 0.12], [0.03, 0.8], [0.05, 0.84], [0, 0.84]], 0, 0, 0, IRON, sides=14)]
    parts += [b(0.02, 0.26, 0.2, x, 0.82, 0, IRON, r=0.006) for x in (-0.12, 0.1)] + [cyl(0.09, 0.2, -0.01, 0.85, 0, WOOD, turn=[0, 0, 90])]
    parts += [tube([[-0.09 + i * 0.0045, 0.95 + math.cos(i * 0.8) * 0.05, math.sin(i * 0.8) * 0.05] for i in range(36)], 0.005, IRON, sides=5), tube([[0.0, 0.98, -0.05], [0.0, 1.25, -0.14], [0, 3.2, -0.6]], 0.004, IRON, sides=5), hit(0.26, 1.1, 0.22, 0, 0, 0)]
    return parts


def runner():
    return [b(7.6, 0.008, 1.15, 0, 0, 0, PLUM), b(7.6, 0.0085, 0.05, 0, 0, -0.5, "#8a6a34 r0.9"), b(7.6, 0.0085, 0.05, 0, 0, 0.5, "#8a6a34 r0.9")]


def swag():
    """Black crepe hung in three loops along the gallery's rail."""
    parts = []
    for i in range(4):
        x = -1.35 + i * 1.42
        parts += [prism([[0.02, 0], [0.18, -0.13], [0.45, -0.235], [0.71, -0.27], [0.97, -0.235], [1.24, -0.13], [1.4, 0], [1.4, -0.05], [1.24, -0.25], [0.97, -0.4], [0.71, -0.45], [0.45, -0.4], [0.18, -0.25], [0.02, -0.05]], 0.03, x, 0, 0, BLACK)] if i < 3 else []
        parts += [prism([[-0.05, 0], [0.05, 0], [0.08, -0.5], [0.02, -0.46], [-0.03, -0.54], [-0.08, -0.48]], 0.035, x, 0, 0.012, BLACK), sph(0.12, 0.12, 0.09, x, -0.07, 0.02, BLACK, sides=10)]
    return parts


def trestle():
    parts = [b(0.5, 0.03, 1.2, 0, 0.8, 0, BOARDS), b(0.54, 0.02, 0.05, 0, 0.785, -0.4, POLE), b(0.54, 0.02, 0.05, 0, 0.785, 0.4, POLE)]
    parts += [b(0.04, 0.84, 0.045, x, 0, z, POLE, turn=[t, 0, 0]) for x in (-0.2, 0.2) for z, t in ((-0.52, 12), (-0.33, -12), (0.33, 12), (0.52, -12))]
    parts += [hit(0.5, 0.83, 1.2, 0, 0, 0), cyl(0.05, 0.42, -0.14, 0.81, -0.33, "#d8d0b8 r0.9", turn=[90, 0, 0]), lathe([[0, 0], [0.035, 0], [0.035, 0.09], [0.03, 0.085], [0.028, 0.01], [0, 0.01]], 0.15, 0.83, 0.48, "#d8d8d0 r0.4")]
    parts += [b(0.02, 0.012, 0.3, 0.17, 0.83, 0.1, "#b89a4a r0.6"), b(0.12, 0.012, 0.02, 0.12, 0.83, -0.05, "#b89a4a r0.6")]
    return parts


def crate(h=0.46):
    parts = [b(0.44, h, 0.4, 0, 0, 0, "#3f3526 r1", solid=True)]
    for y in (0.0, h * 0.34, h * 0.68):
        parts += [b(0.47, h * 0.3, 0.012, 0, y + 0.005, z, BOARDS) for z in (-0.206, 0.206)] + [b(0.012, h * 0.3, 0.42, x, y + 0.005, 0, BOARDS) for x in (-0.228, 0.228)]
    parts += [b(0.11, 0.014, 0.43, (i - 1.5) * 0.119, h, 0, BOARDS) for i in range(4)]
    return parts


def hoist():
    """A post with a crank and an arm that reaches over the rail behind it."""
    parts = [s(0.09, 2.5, 0.09, 0, 0, 0, POLE), b(0.07, 0.07, 0.85, 0, 2.38, -0.32, POLE), tube([[0, 1.9, 0], [0, 2.38, -0.42]], 0.022, POLE, sides=6), b(0.3, 0.03, 0.3, 0, 0, 0, POLE)]
    parts += [cyl(0.15, 0.035, 0, 2.3, -0.62, IRON, turn=[0, 0, 90]), b(0.2, 0.16, 0.06, 0, 0.97, 0.05, IRON, r=0.01), tube([[0, 1.1, 0.05], [0.03, 1.7, -0.03], [0, 2.4, -0.55]], 0.008, "#6b5a40 r1", sides=5)]
    return parts


def gibbet():
    return [s(0.06, 1.6, 0.06, 0, 0, -0.22, POLE), b(0.05, 0.05, 0.34, 0, 1.52, -0.09, POLE), b(0.34, 0.04, 0.34, 0, 0, -0.12, POLE), b(0.3, 0.012, 0.42, 0, 0.0, 0.1, BOARDS), b(0.2, 0.003, 0.004, 0, 0.0125, 0.0, "#c03020 r1"), b(0.004, 0.003, 0.2, 0, 0.0125, 0.0, "#c03020 r1")]


def hard_hat():
    return [lathe([[0, 0], [0.155, 0], [0.16, 0.008], [0.125, 0.02], [0.122, 0.05], [0.105, 0.1], [0.06, 0.135], [0, 0.145]], 0, 0, 0, "#5a4028 r0.5", sides=24), b(0.022, 0.012, 0.23, 0, 0.128, 0, "#4a3420 r0.5", r=0.005)]


def rivets():
    parts = [lathe([[0, 0], [0.1, 0], [0.13, 0.24], [0.136, 0.245], [0.126, 0.24], [0.115, 0.17], [0, 0.17]], 0, 0, 0, "#4a4644 r0.6 m0.6")]
    parts += [cyl(0.03, 0.05, math.cos(k * 2.4) * 0.02 * (k % 5), 0.16 + (k % 3) * 0.012, math.sin(k * 2.4) * 0.02 * (k % 5), "#5a3a2a r0.7 m0.5", turn=[k * 37 % 90, k * 50, 40]) for k in range(16)]
    return parts


def work_lantern():
    return [lathe([[0, 0], [0.08, 0], [0.085, 0.05], [0.05, 0.075], [0.035, 0.09], [0, 0.09]], 0, 0, 0, "#6a2018 r0.45 m0.4"), lathe([[0.04, 0], [0.058, 0.05], [0.04, 0.13]], 0, 0.09, 0, "#ffe0b0 r0.15 a0.2", sides=16), lathe([[0, 0], [0.05, 0], [0.04, 0.055], [0, 0.07]], 0, 0.225, 0, "#6a2018 r0.45 m0.4"),
            tube([[-0.08, 0.05, 0], [-0.075, 0.26, 0], [-0.04, 0.37, 0], [0.04, 0.37, 0], [0.075, 0.26, 0], [0.08, 0.05, 0]], 0.005, IRON)]


G = "haunted_front_gallery_"
PROPS = {
    G + "settee": settee(),
    G + "cradle": prop(cradle(), script=F + "front_cradle"),
    G + "bust": prop(bust(), [model("marble_bust_01", 0, 1.08, 0, scale=0.95)], script=F + "front_turning"),
    G + "windlass": prop(windlass(), merge=True, script=F + "front_windlass"),
    G + "runner": prop(runner(), merge=True),
    G + "swag": prop(swag(), merge=True),
    G + "portrait": prop([], script=F + "front_portrait"),
    G + "drapes": prop([], script=F + "front_drapes"),
    G + "words": prop([], script=F + "front_words"),
    G + "trestle": prop(trestle(), merge=True),
    G + "crate": prop(crate(), merge=True, seats=[{"at": [0, 0.475, 0], "size": [0.45, 0.7, 0.42]}]),
    G + "crate_low": prop(crate(0.34), merge=True),
    G + "hoist": prop(hoist(), merge=True, script=F + "front_hoist"),
    G + "plumb": prop(gibbet(), merge=True, script=F + "front_plumb"),
    G + "hat": prop(hard_hat(), merge=True, script=F + "front_say"),
    G + "rivets": prop(rivets(), merge=True, script=F + "front_say"),
    G + "pail": prop([b(0.27, 0.13, 0.15, 0, 0, 0, "#3a4a44 r0.45 m0.6", r=0.008)], script=F + "front_pail"),
    G + "work_lantern": prop(work_lantern(), merge=True, script=F + "front_lamp"),
}

PLACED = on(2,
    # The gallery.
    P("front_gallery_runner", G + "runner", 0, 8.75), P("front_gallery_settee", G + "settee", 2.45, 7.95), P("front_gallery_cradle", G + "cradle", -2.45, 8.05, 90),
    P("front_gallery_bust", G + "bust", 3.6, 9.36, 200, rooms=["gallery"], face=[0, 1.38, 0], every=2.5), P("front_gallery_windlass", G + "windlass", 1.2, 9.42, 180),
    P("front_gallery_swag", G + "swag", 0.6, 9.71, y=0.93),
    P("front_gallery_list", "document", -3.91, 9.4, 90, y=1.5, text="haunted_front/gallery_card", standing=True, fixed=True),
    P("front_gallery_prudence", G + "portrait", -1.24, 7.585, y=1.72, who="prudence", tall=0.56), P("front_gallery_nobody", G + "portrait", 1.24, 7.585, y=1.72, who="nobody", tall=0.56, dark=True),
    P("front_gallery_adelaide", G + "portrait", 3.915, 11.5, -90, y=1.8, who="adelaide", aloof=True, tall=1.35), P("front_gallery_ambrose", G + "portrait", 3.915, 13.45, -90, y=1.75, who="ambrose", aloof=True, tall=1.0),
    P("front_gallery_cordelia", G + "portrait", -3.915, 11.3, 90, y=1.8, who="cordelia", tall=1.3), P("front_gallery_lemuel", G + "portrait", -3.915, 13.35, 90, y=1.7, who="lemuel", aloof=True, tall=1.0, tilt=-2.5),
    *(P(f"front_gallery_drapes_{i + 1}", G + "drapes", x, 14.83, 180, y=3.02, width=1.3, height=2.5) for i, x in enumerate((-2.6, 0, 2.6))),
    P("front_gallery_drapes_west", G + "drapes", -2.4, 7.575, y=2.95, width=1.3, height=2.75), P("front_gallery_drapes_east", G + "drapes", 2.4, 7.575, y=2.95, width=1.3, height=2.75),
    P("front_gallery_bracket_1", "haunted_house_bracket", 3.92, 9.45, -90, y=1.9, shines=True, energy=0.7), P("front_gallery_bracket_2", "haunted_house_bracket", -3.92, 7.85, 90, y=1.9),
    P("front_gallery_veil_door", G + "words", -3.9, 9.42, 90, y=0.62, lines=["ready or not"], heights=[0.09], font="hand", veiled=True),
    # The planks.
    P("front_gallery_crate_1", G + "crate", 1.0, 1.85, 4), P("front_gallery_trestle", G + "trestle", 0.97, 3.25), P("front_gallery_plans", "document", 0.94, 3.22, -90, y=0.835, text="haunted_front/plans"),
    P("front_gallery_pail", G + "pail", 0.95, 3.7, -80, y=0.83),
    P("front_gallery_rivets", G + "rivets", -1.02, 2.6, prompt="Drop a rivet over the edge", remarks="rivets", noise="haunted_front_rivet", reach_at=[0, 0.14, 0]),
    P("front_gallery_hoist", G + "hoist", -1.12, 4.3, 90, out=[0, 0, -0.62]),
    P("front_gallery_plumb", G + "plumb", 1.0, 4.95), P("front_gallery_crate_2", G + "crate_low", -1.0, 6.2, -6),
    P("front_gallery_hat", G + "hat", -1.0, 6.24, 60, y=0.354, prompt="Try on the hard hat", remarks=["It fits. It is still warm.", "It is a little tight. There is a knock on it, from above."], noise="hotel_coat", reach_size=[0.32, 0.2, 0.32], reach_at=[0, 0.08, 0]),
    P("front_gallery_hat_note", "document", -1.0, 6.075, 85, y=0.358, text="haunted_front/hat_note"),
    P("front_gallery_lantern", G + "work_lantern", 0.98, 6.6, y=0.0, flame_at=[0, 0.12, 0], reach_at=[0, 0.2, 0], lit=True, energy=0.8, reach=5.0),
    P("front_gallery_door_words", G + "words", 0, 7.36, 180, y=2.72, lines=["THIS WAS A WINDOW", "please knock"], heights=[0.12, 0.13], color="d8d0b8", font="sign"),
    P("front_gallery_veil_plank", G + "words", 1.6, 1.385, y=1.7, lines=["she waved", "we waved back"], heights=[0.14], font="hand", veiled=True),
)
LIGHTS = on(2,
    Lt("front_gallery_glow_east", 3.3, 9.3, 2.0, e=0.5, r=5.5, c="#ffb469", panel=False), Lt("front_gallery_glow_west", -3.3, 8.0, 2.0, e=0.4, r=5.0, c="#ffb469", panel=False),
    Lt("front_gallery_window_glow", 0, 14.2, 2.0, e=0.35, r=6.0, c="#7f98c8", panel=False), Lt("front_gallery_well_glow", 0, 11.2, 1.0, e=0.3, r=6.0, c="#ffb469", panel=False),
    Lt("front_gallery_plank_glow", 0.6, 6.2, 1.2, e=0.4, r=4.5, c="#ffb469", panel=False), Lt("front_gallery_plank_cold", 0, 2.2, 2.9, e=0.3, r=5.0, c="#9db6e6", panel=False),
)
VIEWS = [
    {"name": "haunted_front_gallery", "level": 67, "at": [-3.2, 1.67, 8.2], "yaw": 215, "pitch": -8, "fov": 85},
    {"name": "haunted_front_bridge", "level": 67, "at": [0, 1.67, 1.6], "yaw": 180, "pitch": -4, "fov": 85},
]
