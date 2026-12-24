"""The suite's furniture, walls and dinner. The bed and the slab are in white_room_shell.py.

The kinds without "suite" in their names are for the whole floor to share.
"""
from floor_kit import *
from white_room_shell import WHITE, QUILT, LINEN

GOLD = "#c4a866 r0.38 m0.35" # Full metal looks black where there is nothing bright to mirror.

STONE = "#eceee9 r0.25"
SHADE = "#b9c2b4 r0.75"
S = "res://game/props/white_room/suite_"


def leg(tall, x, z, thick=1.0, y=0):
    """A tapering turned leg with a gilt foot and collar."""
    t = thick
    return [lathe([[0.012 * t, 0], [0.017 * t, 0.012], [0.012 * t, 0.03], [0, 0.03]], x, y, z, GOLD, sides=12),
            lathe([[0.012 * t, 0.028], [0.024 * t, tall - 0.1], [0.018 * t, tall - 0.085], [0.029 * t, tall - 0.07], [0.029 * t, tall]], x, y, z, WHITE, sides=12),
            lathe([[0.02 * t, 0], [0.026 * t, 0.006], [0.02 * t, 0.012]], x, y + tall - 0.094, z, GOLD, sides=12)]


def bow(w, y, z, x=0):
    """A gilt ribbon knot, for the top of a frame."""
    return [sph(0.036, 0.036, 0.022, x, y - 0.018, z, GOLD, sides=10),
            *[sph(w, 0.05, 0.016, x + side * (w * 0.5 + 0.012), y - 0.02, z, GOLD, sides=10) for side in (-1, 1)]]


def oval(w, h, depth, x, y, z, mat, turn=None, n=28):
    pts = [[w / 2 * math.sin(2 * math.pi * i / n), h / 2 - h / 2 * math.cos(2 * math.pi * i / n)] for i in range(n)]
    return prism(pts, depth, x, y, z, mat, turn=turn)


def back(w, h, y, z, lean):
    """An upholstered oval back in a molded frame, leaning away from the sitter."""
    a = math.radians(lean)
    out = lambda d: (y + 0.0, z + d)
    loop = [[w / 2 * math.sin(2 * math.pi * i / 28), h / 2 - h / 2 * math.cos(2 * math.pi * i / 28), 0] for i in range(29)]
    tilt = lambda p: [p[0], p[1] * math.cos(a) , -p[1] * math.sin(a)]
    return [tube([tilt(p) for p in loop], 0.019, WHITE, 0, y, z, sides=8),
            tube([tilt([p[0] * 0.93, h / 2 + (p[1] - h / 2) * 0.93, 0.017]) for p in loop], 0.0045, GOLD, 0, y, z + 0.018, sides=6),
            *[b(w * 0.9, h * 0.9, d, 0, y + h * 0.05 - (h * 0.9) * (1 - math.cos(a)) / 2, z - math.sin(a) * h / 2 + o, QUILT, turn=[-lean, 0, 0], shape="sphere", sides=20) for d, o in ((0.09, 0.012), (0.05, -0.012))],
            *[{**q, "at": [q["at"][0], rn(y + h * math.cos(a) - 0.012), rn(z - h * math.sin(a))]} for q in bow(0.06, 0, 0)]]


def seat(w, d, y, z=0):
    return [b(w, 0.055, d, 0, y - 0.095, z, WHITE, r=0.012), b(w - 0.03, 0.006, d + 0.004, 0, y - 0.075, z, GOLD),
            b(w - 0.03, 0.08, d - 0.03, 0, y - 0.05, z, QUILT, r=0.036), hit(w, y, d, 0, 0, z)]


def arm(x, y, z0, z1):
    side = 1 if x > 0 else -1
    return [tube([[0, 0.02, z0], [side * 0.01, 0.04, z0 * 0.4 + z1 * 0.6 - 0.1], [side * 0.012, 0.03, z1 - 0.03], [side * 0.01, 0, z1], [side * 0.004, -0.03, z1 - 0.012]], 0.017, WHITE, x, y, 0, sides=8),
            tube([[0, 0, z1 - 0.05], [0, 0.12, z1 - 0.075], [0, 0.24, z1 - 0.02]], 0.017, WHITE, x, y - 0.23, 0, sides=8),
            b(0.05, 0.034, 0.2, x + side * 0.006, y + 0.032, (z0 + z1) / 2, QUILT, r=0.016)]


def chest(w, d, h, legs):
    """The case of a small commode, open where the drawers go."""
    return [*[p for x in (-1, 1) for z in (-1, 1) for p in leg(legs, x * (w / 2 - 0.025), z * (d / 2 - 0.025))],
            *[b(0.025, h - legs - 0.02, d, x * (w / 2 - 0.0125), legs, 0, WHITE) for x in (-1, 1)],
            b(w - 0.05, h - legs - 0.02, 0.015, 0, legs, -d / 2 + 0.01, WHITE), b(w - 0.04, 0.02, d - 0.01, 0, legs, 0, WHITE),
            b(w + 0.03, 0.022, d + 0.03, 0, h - 0.022, 0, STONE, r=0.009), b(w + 0.008, 0.008, d + 0.008, 0, h - 0.03, 0, GOLD),
            hit(w, h, d, 0, 0, 0)]


def round_table():
    top, high = 1.24, 0.74
    parts = [cyl(top - 0.1, 0.06, 0, high - 0.092, 0, WHITE), cyl(top - 0.09, 0.006, 0, high - 0.075, 0, GOLD),
             lathe([[0, 0], [top / 2 - 0.03, 0], [top / 2 - 0.004, 0.012], [top / 2, 0.022], [top / 2 - 0.006, 0.032], [0, 0.032]], 0, high - 0.032, 0, WHITE, sides=56)]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        parts += leg(high - 0.05, math.cos(a) * 0.5, math.sin(a) * 0.5, 1.35)
    for i in range(24): # Beads round the apron.
        a = i * math.pi / 12
        parts.append(sph(0.016, 0.016, 0.016, math.cos(a) * 0.572, high - 0.07, math.sin(a) * 0.572, GOLD, sides=6))
    return parts + [hit(1.1, high, 0.6, 0, 0, 0), hit(0.6, high, 1.1, 0, 0, 0)]


def console():
    w, d, h = 1.24, 0.4, 0.88
    front = [[-w / 2, 0], [-w / 2, 0.1]] + [[-w / 2 + 0.02 + (w - 0.04) * i / 20, 0.1 + (d - 0.1) * math.sin(math.pi * (i + 0.6) / 21.2) ** 0.6] for i in range(21)] + [[w / 2, 0.1], [w / 2, 0]]
    lie = lambda s, thick, y, mat: prism([[p[0] * s, p[1] * s] for p in front], thick, 0, y - d * s / 2 , -d / 2 + d * s / 2, mat, turn=[90, 0, 0])
    parts = [lie(1.0, 0.03, h - 0.015, STONE), lie(0.965, 0.09, h - 0.075, WHITE), lie(0.972, 0.006, h - 0.115, GOLD), lie(0.972, 0.005, h - 0.04, GOLD), lie(0.62, 0.025, 0.16, WHITE)]
    for x, z in ((-0.55, -0.14), (0.55, -0.14), (-0.36, 0.09), (0.36, 0.09)):
        parts += leg(h - 0.1, x, z, 1.15)
    for side in (-1, 1): # A gilt garland between the front legs.
        parts.append(tube([[side * 0.33 * (1 - i / 8), 0.07 - 0.07 * math.sin(math.pi * i / 8 * 0.5 + 0) + 0.05 * (i / 8) ** 2, 0] for i in range(9)], 0.009, GOLD, 0, h - 0.24, 0.175, sides=6))
    parts += [lathe([[0, 0], [0.05, 0], [0.036, 0.02], [0.06, 0.07], [0.052, 0.13], [0.03, 0.15], [0.036, 0.165], [0, 0.18]], 0, 0.1725, -0.08, GOLD, sides=16), *bow(0.07, h - 0.1, 0.19)]
    return parts + [hit(w, h, d, 0, 0, 0)]


def niche():
    """An arched recess that stands out from a flat wall. The back of it is z = 0."""
    w, arch, deep, plinth, top = 0.74, 1.72, 0.3, 0.62, 2.72
    r = w / 2
    curve = [[-r * math.cos(math.pi * i / 16), arch + r * math.sin(math.pi * i / 16)] for i in range(17)]
    full = w / 2 + 0.13
    face = [[-full, 0], [-full, top - plinth]] + [[full, top - plinth], [full, 0], [r, 0]] + curve[::-1] + [[-r, 0]]
    ring = [[p[0] * 1.06, p[1] if p[1] < arch + 0.001 else arch + (p[1] - arch) * 1.06, 0] for p in curve]
    parts = [prism(face, 0.04, 0, plinth, deep - 0.02, WHITE),
             b(2 * full + 0.06, plinth - 0.03, deep + 0.06, 0, 0, deep / 2 + 0.03, WHITE), b(2 * full + 0.1, 0.03, deep + 0.09, 0, plinth - 0.03, deep / 2 + 0.03, STONE, r=0.012),
             b(2 * full + 0.1, 0.1, deep + 0.09, 0, 0, deep / 2 + 0.03, WHITE), b(2 * full + 0.065, 0.008, deep + 0.066, 0, 0.1, deep / 2 + 0.03, GOLD),
             b(2 * full + 0.06, 0.05, deep + 0.05, 0, top, deep / 2, WHITE, r=0.012), b(2 * full + 0.12, 0.03, deep + 0.08, 0, top + 0.05, deep / 2, WHITE, r=0.01), b(2 * full + 0.03, 0.008, deep + 0.03, 0, top - 0.008, deep / 2, GOLD),
             *[b(0.02, top - plinth, deep - 0.03, side * (full - 0.01), plinth, deep / 2 - 0.02, WHITE) for side in (-1, 1)],
             tube([[-r * 1.06, 0, 0]] + ring + [[r * 1.06, 0, 0]], 0.009, GOLD, 0, plinth, deep + 0.002, sides=6),
             b(2 * full - 0.02, 0.02, deep - 0.03, 0, top - 0.02, deep / 2 - 0.02, SHADE)]
    for i in range(9): # The hollow behind the arch.
        a = math.pi * (i + 0.5) / 9
        parts.append(b(2 * r * math.sin(math.pi / 18) + 0.024, top - plinth, 0.012, -r * math.cos(a) * 1.06, plinth, deep - 0.05 - (deep - 0.07) * math.sin(a), SHADE,
                       turn=[0, math.degrees(math.atan2(math.cos(a) * (deep - 0.07), math.sin(a) * r)), 0]))
    parts += [lathe([[0, 0], [0.03, 0.004], [0.05, 0.03], [0.036, 0.07], [0.014, 0.1], [0, 0.11]], 0, plinth + arch + r + 0.02, deep + 0.004, GOLD, sides=14),
              *[b(0.34, 0.012, 0.006, x, 0.18 + 0.32 * k, deep + 0.062, GOLD) for x in (-0.24, 0.24) for k in (0, 1)],
              *[b(0.012, 0.332, 0.006, x + e * 0.164, 0.18, deep + 0.062, GOLD) for x in (-0.24, 0.24) for e in (-1, 1)]]
    return parts + [hit(2 * full + 0.06, 0.62, deep + 0.06, 0, 0, deep / 2 + 0.03), *[hit(0.13, top - plinth, deep, side * (r + 0.065), plinth, deep / 2) for side in (-1, 1)]]


KINDS = {
    "wr_dining_table": prop(round_table()),
    "wr_dining_chair": prop([*[p for x in (-0.2, 0.2) for z in (-0.19, 0.19) for p in leg(0.4, x, z)], *seat(0.48, 0.46, 0.48),
                             *[tube([[0, 0, 0], [0, 0.12, -0.02]], 0.013, WHITE, x, 0.4, -0.2) for x in (-0.13, 0.13)], *back(0.44, 0.48, 0.5, -0.215, 9)],
                            seats=[{"at": [0, 0.47, 0.02], "size": [0.5, 1.0, 0.5]}]),
    "wr_armchair": prop([*[p for x in (-0.28, 0.28) for z in (-0.25, 0.25) for p in leg(0.34, x, z, 1.15)], *seat(0.66, 0.62, 0.44),
                         *[tube([[0, 0, 0], [0, 0.14, -0.03]], 0.016, WHITE, x, 0.34, -0.27) for x in (-0.19, 0.19)], *back(0.6, 0.56, 0.46, -0.285, 14),
                         *[q for x in (-0.31, 0.31) for q in arm(x, 0.64, -0.3, 0.2)]],
                        seats=[{"at": [0, 0.43, 0.04], "size": [0.66, 1.0, 0.66]}]),
    "wr_sofa": prop([*[p for x in (-0.92, -0.31, 0.31, 0.92) for z in (-0.27, 0.27) for p in leg(0.34, x, z, 1.15)], *seat(1.98, 0.66, 0.44),
                     b(1.96, 0.05, 0.05, 0, 0.42, -0.3, WHITE, r=0.012), b(1.94, 0.05, 0.05, 0, 0.94, -0.36, WHITE, r=0.016), b(1.9, 0.006, 0.054, 0, 0.945, -0.36, GOLD),
                     *[b(0.05, 0.55, 0.05, x, 0.42, -0.335, WHITE, r=0.012, turn=[-6, 0, 0]) for x in (-0.96, -0.32, 0.32, 0.96)],
                     *[b(0.6, 0.47, 0.09, x, 0.46, -0.31, QUILT, r=0.04, turn=[-6, 0, 0]) for x in (-0.64, 0, 0.64)],
                     prism([[-0.4 + 0.8 * i / 16, 0.09 * math.sin(math.pi * i / 16) ** 1.4] for i in range(17)] , 0.045, 0, 0.98, -0.36, WHITE), *bow(0.09, 1.09, -0.335),
                     *[q for x in (-0.98, 0.98) for q in arm(x, 0.66, -0.34, 0.24)]],
                    seats=[{"at": [x, 0.43, 0.04], "size": [0.62, 1.0, 0.7]} for x in (-0.64, 0, 0.64)]),
    "wr_nightstand": prop(chest(0.5, 0.4, 0.64, 0.24), script="white_room/suite_nightstand"),
    "wr_console": prop(console()),
    "wr_niche": prop(niche()),
    "wr_lamp": prop([lathe([[0, 0], [0.075, 0], [0.078, 0.012], [0.05, 0.022], [0.026, 0.05], [0.05, 0.12], [0.058, 0.17], [0.036, 0.23], [0.016, 0.25], [0.014, 0.3], [0, 0.3]], 0, 0, 0, STONE, sides=20),
                     lathe([[0.079, 0], [0.083, 0.006], [0.079, 0.012]], 0, 0.004, 0, GOLD, sides=20), lathe([[0.056, 0], [0.062, 0.006], [0.056, 0.012]], 0, 0.165, 0, GOLD, sides=20),
                     cyl(0.012, 0.16, 0, 0.29, 0, GOLD), sph(0.022, 0.026, 0.022, 0, 0.525, 0, GOLD, sides=10)], script="white_room/suite_lamp"),
}

PROPS = [
    P("dining_table", "wr_dining_table", 8.4, 6.0), P("dining_chair", "wr_dining_chair", 8.4, 5.12),
    P("armchair_west", "wr_armchair", 3.5, 11.9, yaw=100), P("armchair_east", "wr_armchair", 6.9, 11.9, yaw=-100), P("sofa", "wr_sofa", 5.2, 13.75, yaw=180),
    P("nightstand_west", "wr_nightstand", 11.1, 14.6, yaw=180), P("nightstand_east", "wr_nightstand", 14.1, 14.6, yaw=180),
    P("lamp_west", "wr_lamp", 11.1, 14.62, y=0.64), P("lamp_east", "wr_lamp", 14.1, 14.62, y=0.64),
    P("niche_west", "wr_niche", 9.7, 14.85, yaw=180), P("niche_east", "wr_niche", 15.6, 14.85, yaw=180),
    P("console_north", "wr_console", 8.9, 3.52),
]
LIGHTS = []
VIEWS = [
    ("suite_furniture", [5.2, 1.5, 10.2], 180, -14, {}),
    ("suite_dining", [9.6, 1.5, 7.4], 38, -18, {}),
    ("suite_niche", [10.3, 1.5, 12.2], 172, -8, {}),
    ("suite_chair", [7.6, 1.2, 4.3], 225, -22, {}),
]
