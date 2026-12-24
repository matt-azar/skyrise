"""The card room on level 62: poker against empty chairs, baccarat behind a velvet rope, and the
dealing school along the east wall. Scripts are game/props/casino/poker_*.gd."""
from casino_kit import *

TOP = 0.76 # Table tops, as in poker_card_table.gd.
FEATURE, PARLOR, STUD, BACCARAT = (14.3, 6.4), (11.0, 11.7), (15.3, 12.0), (15.8, -1.9)


def slab(shape, thick, y, mat):
    """A flat board cut to a shape of [x, z] points, its underside at y."""
    zs = [p[1] for p in shape]
    top = min(zs)
    deep = max(zs) - top
    # The outline stands up as a prism and is laid down, turning about its middle.
    return prism([[x, z - top] for x, z in shape], thick, 0, y + thick / 2 - deep / 2, top + deep / 2, mat, turn=[90, 0, 0])


def rim(shape, radius, y, mat, sides=8):
    return tube([[x, y, z] for x, z in shape + shape[:1]], radius, mat, sides=sides)


def grown(shape, by):
    """The outline moved outward, for shapes that curve one way or gently."""
    out = []
    for i, (x, z) in enumerate(shape):
        ax, az = shape[i - 1]
        bx, bz = shape[(i + 1) % len(shape)]
        tx, tz = bx - ax, bz - az
        n = math.hypot(tx, tz) or 1
        out.append([x + tz / n * by, z - tx / n * by])
    return out


def oval(long, deep, n=12):
    c = long - deep
    return [[c + deep * math.cos(a), deep * math.sin(a)] for a in (-math.pi / 2 + math.pi * i / n for i in range(n + 1))] + \
           [[-c + deep * math.cos(a), deep * math.sin(a)] for a in (math.pi / 2 + math.pi * i / n for i in range(n + 1))]


def kidney(long, deep, dent, n=40):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        x, z = long * math.cos(a), deep * math.sin(a)
        if z < 0:
            z += dent * math.exp(-(x / 0.5) ** 2)
        out.append([x, z])
    return out


def table(shape, felt, vinyl, feet, solid):
    """Felt inside a padded rail with a brass line, on splayed walnut feet."""
    parts = [slab(shape, 0.02, TOP - 0.02, felt), slab(grown(shape, 0.035), 0.06, TOP - 0.085, WALNUT), rim(grown(shape, 0.045), 0.042, TOP + 0.002, vinyl, 10), rim(grown(shape, 0.075), 0.006, TOP - 0.045, BRASS, 6)]
    for x, z in feet:
        d = math.hypot(x, z) or 1
        parts += [tube([[x, TOP - 0.08, z], [x + x / d * 0.09, 0.05, z + z / d * 0.09]], 0.032, WALNUT), cyl(0.05, 0.06, x + x / d * 0.092, 0, z + z / d * 0.092, BRASS)]
    parts += [hit(w, TOP - 0.01, d, x, 0, z) for w, d, x, z in solid]
    return parts


def chair(seat, piping=BRASS):
    """A club chair of the period: splayed legs, a padded seat and a curved back."""
    parts = []
    for sx in (-1, 1):
        for sz, rake in ((1, 0.03), (-1, -0.07)):
            parts += [tube([[sx * 0.19, 0.42, sz * 0.18], [sx * 0.225, 0.04, sz * 0.18 + rake]], 0.015, WALNUT, sides=6), cyl(0.024, 0.045, sx * 0.227, 0, sz * 0.18 + rake, BRASS)]
        parts.append(tube([[sx * 0.19, 0.4, -0.2], [sx * 0.2, 0.66, -0.25]], 0.014, WALNUT, sides=6))
    parts += [s(0.48, 0.04, 0.46, 0, 0.395, 0, WALNUT, 0.012), b(0.49, 0.085, 0.47, 0, 0.42, 0, seat, 0.035)]
    for x, z, turn in ((0, -0.262, 0), (-0.17, -0.243, 24), (0.17, -0.243, -24)): # Three pads make the curve.
        parts.append(b(0.2, 0.3, 0.06, x, 0.6, z, seat, 0.025, turn=[-9, turn, 0]))
    parts += [tube([[-0.255, 0.9, -0.235], [-0.13, 0.905, -0.292], [0, 0.908, -0.306], [0.13, 0.905, -0.292], [0.255, 0.9, -0.235]], 0.01, piping, sides=6), hit(0.48, 0.5, 0.08, 0, 0.42, -0.25)]
    return prop(parts, lods=True, seats=[{"at": [0, 0.5, 0], "size": [0.56, 0.95, 0.6]}])


def cabinet(w, h, d, top=WALNUT, door=TEAL, handles=True):
    """A walnut stand on short legs, with enamel doors."""
    parts = [s(w, h - 0.15, d, 0, 0.13, 0, WALNUT, 0.012), b(w + 0.03, 0.025, d + 0.03, 0, h - 0.025, 0, top, 0.008), b(w - 0.06, h - 0.24, 0.012, 0, 0.17, d / 2, door, 0.004)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts += [tube([[sx * (w / 2 - 0.05), 0.14, sz * (d / 2 - 0.05)], [sx * (w / 2 - 0.02), 0, sz * (d / 2 - 0.02)]], 0.014, BRASS, sides=6)]
    if handles:
        parts += [b(0.004, h - 0.26, 0.004, 0, 0.18, d / 2 + 0.006, BRASS), sph(0.024, 0.024, 0.024, -0.04, h * 0.55, d / 2 + 0.018, BRASS, 8), sph(0.024, 0.024, 0.024, 0.04, h * 0.55, d / 2 + 0.018, BRASS, 8)]
    return parts


def post(x, z=0.0):
    return [lathe([[0.001, 0], [0.13, 0], [0.13, 0.015], [0.05, 0.035], [0.022, 0.06], [0.019, 0.88], [0.032, 0.9], [0.032, 0.92], [0.012, 0.935], [0.024, 0.955], [0.001, 0.98]], x, 0, z, BRASS, 12)]


def rope(x0, x1, mat):
    return tube([[x0 + (x1 - x0) * i / 8, 0.9 - 0.2 * (1 - (i / 4 - 1) ** 2), 0] for i in range(9)], 0.02, mat)


def lamp_long(w):
    """The coral shade over the feature table, open below and lined with cream."""
    face = [[-w / 2, 0], [w / 2, 0], [w / 2 - 0.16, 0.2], [-w / 2 + 0.16, 0.2]]
    parts = [b(w, 0.012, 0.46, 0, 0, 0, BRASS), b(w - 0.03, 0.006, 0.43, 0, -0.005, 0, "#ffe3b0 g1.6"), prism(face, 0.03, 0, 0.012, 0.2, CORAL, turn=[-34, 0, 0]), prism(face, 0.03, 0, 0.012, -0.2, CORAL, turn=[34, 0, 0]),
             b(w - 0.32, 0.03, 0.22, 0, 0.17, 0, CORAL, 0.01), prism([[-0.21, 0], [0.21, 0], [0.1, 0.18], [-0.1, 0.18]], 0.025, -w / 2 + 0.07, 0.012, 0, CORAL, turn=[0, 90, 0]), prism([[-0.21, 0], [0.21, 0], [0.1, 0.18], [-0.1, 0.18]], 0.025, w / 2 - 0.07, 0.012, 0, CORAL, turn=[0, 90, 0])]
    for x in (-w / 3, w / 3):
        parts += [cyl(0.016, 1.45, x, 0.19, 0, BRASS), cyl(0.1, 0.02, x, 1.63, 0, BRASS)]
    parts += [starburst(0.13, 0.01, 0, 0.0, 0.245, GOLD), starburst(0.13, 0.01, 0, 0.0, -0.245, GOLD)]
    return parts


def lamp_round(color):
    return [lathe([[0.36, 0], [0.35, 0.03], [0.2, 0.17], [0.05, 0.23], [0.001, 0.235]], 0, 0, 0, color, 28), cyl(0.68, 0.008, 0, 0.008, 0, "#ffe3b0 g1.6"), rim([[0.36 * math.cos(a), 0.36 * math.sin(a)] for a in (2 * math.pi * i / 28 for i in range(28))], 0.008, 0.002, BRASS, 6),
            cyl(0.016, 1.42, 0, 0.22, 0, BRASS), cyl(0.1, 0.02, 0, 1.63, 0, BRASS)]


def sputnik():
    """The baccarat corner's chandelier: a brass ball with rays and bulbs, like a small star."""
    parts = [sph(0.26, 0.26, 0.26, 0, -0.13, 0, BRASS, 20), cyl(0.02, 0.82, 0, 0.1, 0, BRASS), cyl(0.14, 0.025, 0, 0.92, 0, BRASS)]
    n = 26
    for i in range(n): # Even over a ball.
        y = 1 - 2 * (i + 0.5) / n
        r, a = math.sqrt(1 - y * y), i * 2.39996
        if y > 0.86:
            continue
        w = (r * math.cos(a), y * 0.8, r * math.sin(a))
        long = 0.62 if i % 2 else 0.44
        parts += [tube([[w[0] * 0.1, w[1] * 0.1, w[2] * 0.1], [w[0] * long, w[1] * long, w[2] * long]], 0.0065, BRASS, sides=5), sph(0.055, 0.055, 0.055, w[0] * long, w[1] * long - 0.0275, w[2] * long, "#fff0cc g2.2", 10)]
    return parts


def leaf(i):
    """One blade of a snake plant, leaning out of its pot."""
    tall, wide, lean, way = 0.5 + (i * 37 % 7) * 0.06, 0.028 + (i % 3) * 0.004, 4 + (i * 5 % 12), i * 137.5
    r = 0.03 + (i % 4) * 0.02 + tall / 2 * math.sin(math.radians(lean))
    a = math.radians(way)
    return prism([[-wide * 0.6, 0], [wide * 0.6, 0], [wide, tall * 0.4], [wide * 0.7, tall * 0.8], [0, tall], [-wide * 0.7, tall * 0.8], [-wide, tall * 0.4]], 0.006, r * math.sin(a), 0.36, r * math.cos(a), ["#2f6b3c r0.5", "#4a8a4c r0.5", "#254f30 r0.5"][i % 3], turn=[lean, way % 360, 0])


ROUND = [[0.86 * math.cos(a), 0.86 * math.sin(a)] for a in (2 * math.pi * i / 36 for i in range(36))]
SMALL = [[0.88 * math.cos(a), 0.88 * math.sin(a)] for a in (2 * math.pi * i / 36 for i in range(36))]

PROPS = {
    "casino_poker_feature": prop(table(oval(1.6, 0.78), FELT["teal"], VINYL["red"], [(-1.05, -0.36), (-1.05, 0.36), (1.05, -0.36), (1.05, 0.36)], [(2.2, 1.6, 0, 0), (3.1, 0.8, 0, 0)]), script="casino/poker_table"),
    "casino_poker_parlor": prop(table(ROUND, FELT["green"], VINYL["teal"], [(-0.42, -0.42), (-0.42, 0.42), (0.42, -0.42), (0.42, 0.42)], [(1.7, 0.8, 0, 0), (0.8, 1.7, 0, 0), (1.3, 1.3, 0, 0)]), script="casino/poker_table"),
    "casino_poker_stud": prop(table(SMALL, FELT["red"], VINYL["cream"], [(-0.42, -0.42), (-0.42, 0.42), (0.42, -0.42), (0.42, 0.42)], [(1.7, 0.8, 0, 0), (0.8, 1.7, 0, 0), (1.3, 1.3, 0, 0)]), script="casino/poker_stud"),
    "casino_poker_baccarat": prop(table(kidney(1.5, 0.74, 0.16), FELT["night"], VINYL["cream"], [(-0.9, -0.3), (-0.9, 0.3), (0.9, -0.3), (0.9, 0.3)], [(2.9, 0.6, 0, 0), (2.2, 1.24, 0, 0.05)])
        + [b(0.14, 0.09, 0.05, 0.3, TOP, -0.46, "#ecdcb6 r0.35", 0.012)] + [b(0.1, 0.005, 0.004, 0.3, TOP + 0.022 + i * 0.013, -0.434, BRASS) for i in range(5)], script="casino/poker_baccarat"),
    "casino_poker_chair_red": chair(VINYL["red"]),
    "casino_poker_chair_teal": chair(VINYL["teal"]),
    "casino_poker_chair_cream": chair(VINYL["cream"]),
    "casino_poker_chair_night": chair("#1b2a52 r0.4"),
    "casino_poker_chair_ivy": chair("#1e6b46 r0.4", "#ffd98a r0.3 g0.5"),
    "casino_poker_fence_a": prop(post(-0.8) + [rope(-0.77, 0.77, "#7c1626 r0.9"), hit(1.6, 1.0, 0.08, 0, 0, 0)]),
    "casino_poker_fence_end": prop(post(0) + [hit(0.1, 1.0, 0.1, 0, 0, 0)], merge=True),
    "casino_poker_rope": prop(post(-0.8) + post(0.8) + [hit(0.1, 1.0, 0.1, -0.8, 0, 0), hit(0.1, 1.0, 0.1, 0.8, 0, 0)], merge=True, script="casino/poker_rope"),
    "casino_poker_rail": prop([b(2.4, 0.045, 0.22, 0, 1.03, 0, WALNUT, 0.015), tube([[-1.15, 0.2, 0.09], [1.15, 0.2, 0.09]], 0.02, BRASS), tube([[-1.2, 1.09, -0.06], [1.2, 1.09, -0.06]], 0.013, BRASS), hit(2.4, 1.07, 0.16, 0, 0, 0)]
        + [q for x in (-1.1, 0, 1.1) for q in (cyl(0.045, 1.03, x, 0, 0, BRASS), cyl(0.2, 0.02, x, 0, 0, BRASS), cyl(0.02, 0.07, x, 1.03, -0.06, BRASS))]),
    "casino_poker_lamp_long": prop(lamp_long(1.9)),
    "casino_poker_lamp_teal": prop(lamp_round(TURQUOISE)),
    "casino_poker_lamp_cream": prop(lamp_round(TANGERINE)),
    "casino_poker_chandelier": prop(sputnik(), lods=True),
    # The dealing school
    "casino_poker_desk": prop([s(1.2, 0.05, 0.62, 0, TOP - 0.055, 0, WALNUT, 0.012), b(1.1, 0.006, 0.52, 0, TOP - 0.006, 0, FELT["green"]), b(1.1, 0.1, 0.03, 0, TOP - 0.16, -0.27, WALNUT), hit(1.2, TOP - 0.03, 0.5, 0, 0, 0)] + splayed_legs(1.14, 0.56, TOP - 0.05), script="casino/poker_riffle"),
    "casino_poker_house_table": prop([slab([[0.5 * math.cos(2 * math.pi * i / 28), 0.36 * math.sin(2 * math.pi * i / 28)] for i in range(28)], 0.03, TOP - 0.034, WALNUT), slab([[0.45 * math.cos(2 * math.pi * i / 28), 0.31 * math.sin(2 * math.pi * i / 28)] for i in range(28)], 0.003, TOP - 0.003, FELT["night"]), hit(0.8, TOP - 0.01, 0.6, 0, 0, 0)] + splayed_legs(0.62, 0.46, TOP - 0.03), script="casino/poker_house"),
    "casino_poker_shuffler": prop(cabinet(0.86, 0.92, 0.42), script="casino/poker_shuffler"),
    "casino_poker_tray": prop(cabinet(0.86, 0.94, 0.42, FELT["green"], CORAL), script="casino/poker_tray"),
    "casino_poker_pedestal": prop([s(0.3, 0.93, 0.3, 0, 0, 0, WALNUT, 0.01), b(0.36, 0.025, 0.36, 0, 0.92, 0, WALNUT, 0.008), b(0.36, 0.05, 0.36, 0, 0, 0, BRASS, 0.01), b(0.25, 0.3, 0.012, 0, 0.5, 0.148, "#7c1e26 r0.4", 0.004), b(0.074, 0.016, 0.103, 0.11, 0.945, 0.05, "#f3ecd9 r0.7", turn=[0, 12, 0])], script="casino/poker_hat"),
    "casino_poker_foul_line": prop([b(1.1, 0.006, 0.05, 0, 0, 0, BRASS)]),
    "casino_poker_case": prop([s(0.42, 0.94, 0.4, 0, 0.05, 0, WALNUT, 0.012), b(0.48, 0.05, 0.46, 0, 0, 0, BRASS, 0.01), s(0.46, 0.03, 0.44, 0, 0.98, 0, WALNUT, 0.008), b(0.35, 0.006, 0.32, 0, 1.01, 0, "#4a0f1c r0.95"), b(0.36, 0.12, 0.008, 0, 0.785, 0.201, BRASS, 0.003), starburst(0.13, 0.01, 0, 0.42, 0.205, GOLD), hit(0.4, 0.32, 0.38, 0, 1.0, 0)], script="casino/poker_case"),
    "casino_poker_chalk": prop([b(1.5, 1.2, 0.03, 0, 0.94, 0.015, WALNUT, 0.012), b(1.38, 1.08, 0.006, 0, 1.0, 0.031, "#1c2a26 r0.95"), b(1.3, 0.03, 0.07, 0, 0.955, 0.05, WALNUT, 0.008), cyl(0.012, 0.09, 0.3, 0.98, 0.06, "#f4f2e6 r0.9", turn=[0, 0, 90]), b(0.12, 0.035, 0.045, 0.48, 0.985, 0.055, "#6a5038 r0.9", 0.008)], script="casino/poker_chalk"),
    "casino_poker_ranks": prop([b(1.2, 1.52, 0.03, 0, 0.9, 0.0, BRASS, 0.012), b(1.15, 1.47, 0.022, 0, 0.925, 0.012, "#12333a r0.5", 0.008)], script="casino/poker_ranks"),
    "casino_poker_frame": prop([b(0.19, 0.23, 0.012, 0, 0, 0, BRASS, 0.004)]),
    "casino_poker_frame_wide": prop([b(0.27, 0.33, 0.01, 0, 0, 0, BRASS, 0.004)]),
    "casino_poker_ashstand": prop([cyl(0.26, 0.02, 0, 0, 0, BRASS), cyl(0.022, 0.55, 0, 0.02, 0, BRASS), lathe([[0.001, 0], [0.05, 0], [0.12, 0.045], [0.115, 0.05], [0.05, 0.015], [0.001, 0.014]], 0, 0.56, 0, CHROME, 18), hit(0.2, 0.6, 0.2, 0, 0, 0)]),
    "casino_poker_planter": prop([lathe([[0.001, 0.12], [0.13, 0.12], [0.2, 0.42], [0.185, 0.42], [0.16, 0.36], [0.001, 0.36]], 0, 0, 0, TURQUOISE, 20), cyl(0.33, 0.02, 0, 0.36, 0, "#2a1d14 r1"), hit(0.36, 0.9, 0.36, 0, 0, 0)]
        + [tube([[0.1 * math.cos(a), 0.14, 0.1 * math.sin(a)], [0.17 * math.cos(a), 0, 0.17 * math.sin(a)]], 0.012, BRASS, sides=6) for a in (0.6, 2.7, 4.8)]
        + [leaf(i) for i in range(15)]),
    "casino_poker_wires": prop([cyl(0.01, 0.5, 0, 0, 0, BRASS), cyl(0.05, 0.015, 0, 0.455, 0, BRASS)], merge=True),
}


def around(name, kind, at, spots, back=0.36):
    """Chairs facing a table: spots are the edge's [x, z] and the point each one looks at."""
    out = []
    for i, (x, z, tx) in enumerate(spots, 1):
        dx, dz = tx - x, -z
        n = math.hypot(dx, dz)
        out.append(P(f"{name}{i}", kind, at[0] + x - dx / n * back, at[1] + z - dz / n * back, round(math.degrees(math.atan2(dx, dz)), 1)))
    return out


def place():
    fx, fz = FEATURE
    px, pz = PARLOR
    sx, sz = STUD
    bx, bz = BACCARAT
    # The chairs must stand where poker_table.gd has its seats.
    feature = [(-1.44, 0.47, -0.82), (-1.48, -0.42, -0.82), (-0.74, -0.78, -0.74), (0.74, -0.78, 0.74), (1.55, -0.25, 0.82)]
    parlor = [(-0.82, 0.27, 0), (-0.51, -0.7, 0), (0.51, -0.7, 0), (0.82, 0.27, 0)]
    props = [
        P("poker_feature", "casino_poker_feature", fx, fz, rules="holdem"),
        *around("poker_feature_chair", "casino_poker_chair_red", FEATURE, feature),
        *around("poker_ivy_chair", "casino_poker_chair_ivy", FEATURE, [(0, -0.78, 0)]),
        P("poker_feature_mine", "casino_poker_chair_red", fx - 0.05, fz + 1.28, 180),
        P("poker_feature_lamp", "casino_poker_lamp_long", fx, fz, 0, 2.1),
        P("poker_feature_rail_north", "casino_poker_rail", fx, fz - 2.55, 180),
        P("poker_feature_rail_west", "casino_poker_rail", fx - 3.3, fz + 0.1, -90),
        P("poker_ashstand_a", "casino_poker_ashstand", fx + 1.45, fz + 1.45),
        P("poker_parlor", "casino_poker_parlor", px, pz, rules="draw", chairs="PokerParlorChair"),
        *around("poker_parlor_chair", "casino_poker_chair_teal", PARLOR, parlor),
        P("poker_parlor_mine", "casino_poker_chair_teal", px + 0.05, pz + 1.36, 180),
        P("poker_parlor_lamp", "casino_poker_lamp_teal", px, pz, 0, 2.1),
        P("poker_stud", "casino_poker_stud", sx, sz),
        *around("poker_stud_chair", "casino_poker_chair_cream", STUD, [(0, 0.88, 0), (-0.88, 0, 0), (0, -0.88, 0), (0.88, 0, 0)], 0.42),
        P("poker_stud_lamp", "casino_poker_lamp_cream", sx, sz, 0, 2.1),
        # Baccarat
        P("poker_baccarat", "casino_poker_baccarat", bx, bz),
        *around("poker_baccarat_chair", "casino_poker_chair_night", BACCARAT, [(-1.42, 0.24, 0), (-0.95, 0.6, -0.3), (0.95, 0.6, 0.3), (1.42, 0.24, 0)], 0.42),
        P("poker_baccarat_mine", "casino_poker_chair_night", bx - 0.05, bz + 1.26, 180),
        P("poker_chandelier", "casino_poker_chandelier", bx, bz, 0, 2.8),
        P("poker_rope", "casino_poker_rope", bx, 1.6),
        P("poker_fence_a", "casino_poker_fence_a", 12.6, 1.6), P("poker_fence_b", "casino_poker_fence_a", 14.2, 1.6), P("poker_fence_c", "casino_poker_fence_a", 17.4, 1.6, 180), P("poker_fence_d", "casino_poker_fence_a", 19.0, 1.6, 180),
        P("poker_fence_e", "casino_poker_fence_a", 11.8, 0.8, 90), P("poker_fence_f", "casino_poker_fence_a", 11.8, -0.8, 90), P("poker_fence_g", "casino_poker_fence_a", 11.8, -2.4, 90),
        P("poker_fence_end_a", "casino_poker_fence_end", 11.8, -3.2), P("poker_fence_end_b", "casino_poker_fence_end", 11.8, 1.6),
        sign("poker_baccarat_sign", bx, 1.6, 0, 2.72, "Baccarat", 1.9, 0.56, style="neon", ink="ffb23a", font="script", both_sides=True),
        *[P(f"poker_wire_{i}", "casino_poker_wires", x, z, 0, y) for i, (x, z, y) in enumerate(((bx - 0.8, 1.6, 3.27), (bx + 0.8, 1.6, 3.27), (8.12, 8.0, 3.3), (8.12, 10.6, 3.3)))],
        P("poker_planter_a", "casino_poker_planter", 19.4, 1.15), P("poker_planter_b", "casino_poker_planter", 19.4, -4.3),
        # The dealing school
        P("poker_desk", "casino_poker_desk", 19.35, 3.7, -90),
        P("poker_shuffler", "casino_poker_shuffler", 19.55, 5.25, -90),
        P("poker_card_house", "casino_poker_house_table", 19.3, 6.95, -90),
        P("poker_tray", "casino_poker_tray", 19.55, 8.6, -90),
        P("poker_hat", "casino_poker_pedestal", 18.9, 13.5),
        P("poker_hat_line", "casino_poker_foul_line", 18.9, 13.3, 0, 0.0),
        # The south wall
        P("poker_ranks", "casino_poker_ranks", 9.15, 14.84, 180),
        P("poker_case", "casino_poker_case", 13.15, 14.5, 180),
        P("poker_chalk", "casino_poker_chalk", 17.1, 14.84, 180),
        P("poker_planter_c", "casino_poker_planter", 12.4, 14.5),
        # Things to read
        P("poker_rules_holdem", "document", fx - 0.7, fz - 2.55, 180, 1.078, text="casino_poker/holdem"),
        P("poker_notes", "document", fx - 3.3, fz + 0.6, -84, 1.078, text="casino_poker/notes"),
        P("poker_rules_draw", "document", 10.25, 14.835, 180, 1.55, text="casino_poker/draw", standing=True, fixed=True),
        P("poker_rules_frame", "casino_poker_frame_wide", 10.25, 14.842, 180, 1.385),
        P("poker_rules_baccarat", "document", bx - 0.88, bz + 0.33, 12, TOP + 0.003, text="casino_poker/baccarat"),
        P("poker_ivy_frame", "casino_poker_frame", fx + 0.55, fz - 2.55, 180, 1.075), P("poker_ivy_card", "document", fx + 0.55, fz - 2.575, 180, 1.19, text="casino_poker/ivy", standing=True),
        P("poker_lessons", "document", 19.42, 4.15, -90, TOP + 0.003, text="casino_poker/school"),
        sign("poker_sign", 8.12, 9.3, -90, 2.6, "CARD ROOM", 3.0, 0.72, small="POKER   BACCARAT   DEALING SCHOOL", chase=2.0, both_sides=True),
        sign("poker_school_sign", 19.82, 5.2, -90, 2.3, "DEALING SCHOOL", 1.9, 0.4, style="plain", board="#12595c r0.5"),
    ]
    lights = [
        Lt("poker_light_feature", fx - 0.55, fz, 2.05, (0.2, 0.2), 1.1, 5.5, WARM, panel=False, rep=(2, 1, 1.1, 0)),
        Lt("poker_light_parlor", px, pz, 2.05, (0.2, 0.2), 1.4, 5, WARM, panel=False),
        Lt("poker_light_stud", sx, sz, 2.05, (0.2, 0.2), 1.3, 5, WARM, panel=False),
        Lt("poker_light_baccarat", bx, bz, 2.45, (0.3, 0.3), 1.7, 7, WARM, panel=False),
        Lt("poker_light_school", 18.5, 5.0, 3.3, (0.2, 0.2), 1.0, 6, WARM, panel=False),
        Lt("poker_light_hat", 18.6, 11.6, 3.3, (0.2, 0.2), 0.9, 6, WARM, panel=False),
        Lt("poker_light_south", 13.1, 13.6, 3.3, (0.2, 0.2), 0.9, 5.5, ROSE, panel=False),
        Lt("poker_light_west", 9.4, 7.6, 3.3, (0.2, 0.2), 0.9, 6, WARM, panel=False),
    ]
    return {"props": on(1, *props), "lights": on(1, *lights)}


def _view(name, x, z, yaw, pitch, y=1.67, **k):
    return {"name": name, "level": 62, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    _view("room", 8.6, 14.0, -40, -6), _view("from_gallery", 6.6, 9.3, -90, 0), _view("feature", 14.3, 8.6, 0, -28), _view("feature_side", 11.9, 3.3, -140, -18),
    _view("parlor", 11.0, 13.7, 0, -30), _view("stud", 16.8, 13.4, 45, -28), _view("rope", 15.8, 3.6, 0, -8), _view("baccarat", 13.0, 0.4, -50, -14),
    _view("school", 17.2, 3.2, -130, -14), _view("hat", 18.9, 14.4, 0, -22), _view("south", 14.2, 9.8, 170, -4), _view("ranks", 9.6, 13.0, 172, 0), _view("case", 13.15, 13.4, 180, -24),
    _view("feature_seat", 14.3, 8.6, 0, -28, station="Generated/Props/PokerFeature/Station", use=True), _view("parlor_seat", 11, 13.7, 0, -28, station="Generated/Props/PokerParlor/Station", use=True),
    _view("baccarat_seat", 15.8, 0, 0, -28, station="Generated/Props/PokerBaccarat/Station", use=True), _view("riffle_seat", 18.4, 3.7, -90, -28, station="Generated/Props/PokerDesk/Station", use=True),
    _view("house_seat", 18.4, 6.95, -90, -28, station="Generated/Props/PokerCardHouse/Station", use=True), _view("hat_seat", 18.9, 14.4, 0, -22, station="Generated/Props/PokerHat/Station", use=True),
]
