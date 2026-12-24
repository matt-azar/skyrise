"""The keno lounge and the race book on level 62, west: what stands in them and where.

South is the lounge, whose chairs face the board on the west wall. North is the race book, with
the mechanical derby in the middle, chalkboards on the north wall and windows on the west one.
"""
from casino_kit import *

TURF = 0.8 # The height of the derby's table, as in keno_derby.gd.


def parlor():
    """The keno wall: back counter, board frame, blower stand and front counter. Its back is the wall."""
    x0, x1 = -3.6, 4.6
    mid, wide = (x0 + x1) / 2, x1 - x0
    o = [
        # Back counter
        hit(wide, 0.95, 0.72, mid, 0, 0.37), b(wide, 0.05, 0.76, mid, 0.92, 0.38, WALNUT, r=0.015), b(wide - 0.06, 0.86, 0.66, mid, 0.06, 0.35, TEAL), b(wide - 0.1, 0.06, 0.6, mid, 0, 0.33, INK),
        # The wall behind, and the frame of the board
        b(wide, 2.62, 0.04, mid, 0.95, 0.02, NIGHT),
        b(5.24, 0.1, 0.09, -0.9, 3.45, 0.065, BRASS, r=0.02), b(5.24, 0.1, 0.09, -0.9, 1.45, 0.065, BRASS, r=0.02), b(0.1, 1.9, 0.09, -3.47, 1.55, 0.065, BRASS, r=0.02), b(0.1, 1.9, 0.09, 1.67, 1.55, 0.065, BRASS, r=0.02),
        b(1.24, 2.1, 0.05, 2.4, 1.45, 0.045, "#1d1420 r0.4"), b(1.3, 0.04, 0.07, 2.4, 3.51, 0.055, GOLD), b(1.3, 0.04, 0.07, 2.4, 1.45, 0.055, GOLD), b(1.1, 0.02, 0.06, 2.4, 2.72, 0.055, GOLD),
        # The grille over the board that Lena's voice comes from
        *[b(0.02, 0.1, 0.02, 2.0 + i * 0.05, 3.56, 0.06, BRASS) for i in range(17)],
        # The stand of the blower: a round drum with fins
        cyl(0.5, 0.05, 3.9, 0.97, 0.47, WALNUT), lathe([[0.2, 0], [0.2, 0.05], [0.15, 0.08], [0.15, 0.13], [0.24, 0.17], [0.22, 0.19], [0.0001, 0.19]], 3.9, 1.02, 0.47, BRASS, sides=28),
        lathe([[0.042, 0], [0.042, 0.12], [0.06, 0.14], [0.06, 0.155], [0.037, 0.155]], 3.9, 1.96, 0.47, BRASS, sides=18),
        starburst(0.68, 0.02, 3.9, 1.88, 0.05, GOLD), starburst(0.44, 0.02, 3.9, 2.12, 0.07, CORAL),
        # Front counter, with a ledge for elbows
        hit(5.2, 1.0, 0.62, 0, 0, 2.2), b(5.2, 0.96, 0.54, 0, 0.04, 2.2, WALNUT, r=0.02), b(5.36, 0.045, 0.72, 0, 0.98, 2.2, "marble_black", r=0.02), b(5.2, 0.05, 0.03, 0, 0.86, 2.48, BRASS), b(5.2, 0.1, 0.03, 0, 0.02, 2.48, BRASS),
        *[starburst(0.2 if i % 2 else 0.27, 0.02, -2.2 + i * 1.1, 0.48 - (0.2 if i % 2 else 0.27), 2.485, GOLD if i % 2 else CORAL) for i in range(5)],
        # On it: the stamp, the button, the clipboard and trays
        b(0.13, 0.03, 0.2, 0.1, 1.025, 2.32, "metal_dark", r=0.01), b(0.05, 0.13, 0.05, 0.1, 1.05, 2.27, "metal_dark"), b(0.05, 0.035, 0.18, 0.1, 1.17, 2.33, CORAL, r=0.012), cyl(0.05, 0.05, 0.1, 1.11, 2.39, WALNUT),
        cyl(0.13, 0.025, 0.5, 1.025, 2.32, BRASS), sph(0.085, 0.06, 0.085, 0.5, 1.035, 2.32, "#d8382a r0.25 g0.5"),
        b(0.21, 0.012, 0.29, -0.52, 1.025, 2.22, WALNUT, turn=[0, 8, 0]), b(0.18, 0.003, 0.24, -0.52, 1.037, 2.225, "#efe6cc r0.8", turn=[0, 8, 0]), b(0.07, 0.014, 0.03, -0.505, 1.037, 2.11, CHROME, turn=[0, 8, 0]),
        # Behind: ledgers, ticket stock and a cash drawer
        *[b(0.045, 0.22, 0.17, -3.2 + i * 0.05, 0.97, 0.25, VINYL["red"] if i % 3 else "#d9b36a r0.7") for i in range(9)],
        *[b(0.19, 0.03 + 0.02 * (i % 3), 0.23, -2.2 + i * 0.3, 0.97, 0.42, "#efe6cc r0.85") for i in range(4)],
        b(0.42, 0.2, 0.4, 0.1, 0.97, 0.36, "#6b7f78 r0.4 m0.3", r=0.03), b(0.36, 0.1, 0.12, 0.1, 1.15, 0.28, "#6b7f78 r0.4 m0.3", r=0.03), *[cyl(0.022, 0.012, -0.03 + (i % 5) * 0.06, 1.17, 0.42 + (i // 5) * 0.045, CREAM) for i in range(10)],
    ]
    return prop(o, script="casino/keno_parlor")


def blanks(x, y, z, slope=0):
    """A few blank tickets and a crayon beside them. keno_desk.gd lays the real one on top."""
    return [b(0.17, 0.001, 0.215, x, y + i * 0.0014, z, "#efe6cc r0.8", turn=[slope, 3 * i - 3, 0]) for i in range(3)] + [cyl(0.009, 0.075, x + 0.105, y - 0.03, z - 0.03, "#1b191d r0.5", turn=[90 + slope, 0, 0])]


def desk():
    """The writing slope of the counter. Its paper's place is in keno_desk.gd."""
    return prop([b(0.44, 0.02, 0.32, 0, 1.03, 0, WALNUT, turn=[14, 0, 0]), b(0.42, 0.04, 0.03, 0, 1.025, -0.13, WALNUT), cyl(0.07, 0.08, 0.3, 1.025, -0.02, VINYL["teal"]), *blanks(0, 1.058, 0, 14),
                 *[tube([[0.3 + 0.012 * math.cos(i * 1.6), 1.04, -0.02 + 0.012 * math.sin(i * 1.6)], [0.3 + 0.026 * math.cos(i * 1.6), 1.135, -0.02 + 0.026 * math.sin(i * 1.6)]], 0.004, "#1b191d r0.5", sides=6) for i in range(4)]],
                script="casino/keno_desk")


def chair(color):
    """A lounge chair with a crayon pocket and a writing arm on the sitter's right (-X)."""
    v = VINYL[color]
    o = [b(0.64, 0.17, 0.62, 0, 0.27, 0.02, v, r=0.06), b(0.62, 0.62, 0.15, 0, 0.4, -0.28, v, r=0.07, turn=[-12, 0, 0]), b(0.5, 0.2, 0.05, 0, 0.8, -0.27, "#ddceb0 r0.4", r=0.024, turn=[-12, 0, 0]),
         b(0.7, 0.05, 0.62, 0, 0.23, 0, WALNUT, r=0.02), *splayed_legs(0.62, 0.58, 0.24)]
    for side in (-1, 1):
        o += [b(0.06, 0.05, 0.52, side * 0.37, 0.54, 0.03, WALNUT, r=0.02), tube([[side * 0.36, 0.25, 0.2], [side * 0.37, 0.55, 0.24]], 0.016, WALNUT, sides=6), tube([[side * 0.36, 0.25, -0.2], [side * 0.37, 0.55, -0.18]], 0.016, WALNUT, sides=6)]
    o += [b(0.28, 0.022, 0.36, -0.42, 0.6, 0.14, WALNUT, r=0.01), cyl(0.03, 0.06, -0.4, 0.56, 0.12, BRASS),
          b(0.02, 0.13, 0.2, -0.4, 0.36, 0.04, "#7a4a26 r0.7", r=0.008), *[cyl(0.009, 0.07, -0.4, 0.45, -0.02 + i * 0.035, "#1b191d r0.5") for i in range(4)]]
    o += [*blanks(-0.42, 0.6225, 0.14), tube([[0.42, 0.56, -0.18], [0.42, 0.86, -0.18]], 0.007, BRASS, sides=6), sph(0.04, 0.04, 0.04, 0.42, 0.855, -0.18, VINYL["cream"], sides=8)]
    o.append(hit(0.78, 0.44, 0.66, 0, 0, 0))
    o.append(hit(0.62, 0.5, 0.14, 0, 0.44, -0.3))
    return prop(o, script="casino/keno_chair", seats=[{"at": [0, 0.44, 0.04], "size": [0.62, 0.95, 0.62]}])


def derby():
    """The still parts of the derby table: cabinet, turf, infield, rim, glass and the apron for bets."""
    long, deep = 4.36, 2.0
    o = [hit(long, 0.98, deep, 0, 0, 0), hit(3.7, 0.84, 0.48, 0, 0, 1.2),
         b(long, 0.4, deep, 0, 0.38, 0, WALNUT, r=0.03), b(long - 0.1, 0.03, deep - 0.1, 0, 0.77, 0, FELT["green"]),
         b(long + 0.02, 0.04, deep + 0.02, 0, 0.44, 0, BRASS), b(long + 0.02, 0.025, deep + 0.02, 0, 0.72, 0, BRASS)]
    for sz in (-1, 1): o += [b(long, 0.26, 0.05, 0, 0.74, sz * (deep / 2 - 0.025), WALNUT, r=0.012), b(long, 0.012, 0.06, 0, 0.997, sz * (deep / 2 - 0.028), BRASS)]
    for sx in (-1, 1): o += [b(0.05, 0.26, deep, sx * (long / 2 - 0.025), 0.74, 0, WALNUT, r=0.012), b(0.06, 0.012, deep, sx * (long / 2 - 0.028), 0.997, 0, BRASS)]
    # Legs like a great radiogram's
    for sx in (-1, 0, 1):
        for sz in (-1, 1): o += [tube([[sx * 1.85, 0.4, sz * 0.75], [sx * 1.95, 0.04, sz * 0.86]], 0.04, WALNUT), cyl(0.07, 0.08, sx * 1.95, 0, sz * 0.86, BRASS)]
    # Apron
    o += [b(3.7, 0.05, 0.5, 0, 0.79, 1.22, WALNUT, r=0.015), b(3.7, 0.16, 0.05, 0, 0.64, 1.44, WALNUT, r=0.015), b(3.66, 0.02, 0.012, 0, 0.72, 1.468, BRASS)]
    for sx in (-1, 1): o += [b(0.012, 0.012, 0.44, sx * 1.17, 0.84, 1.21, BRASS), b(0.33, 0.006, 0.38, sx * 1.5, 0.84, 1.2, FELT["red"])]
    o += [b(0.32, 0.02, 0.01, 1.5, 0.846, 1.31, BRASS), b(0.03, 0.02, 0.2, 1.66, 0.846, 1.21, BRASS), b(0.28, 0.09, 0.06, 1.5, 0.845, 1.05, WALNUT, r=0.01), b(0.22, 0.012, 0.006, 1.5, 0.88, 1.083, INK)]
    # The bell for the race, and the grille the call comes from
    o += [cyl(0.075, 0.012, 1.24, 0.84, 1.32, WALNUT), lathe([[0.04, 0], [0.036, 0.02], [0.022, 0.034], [0.005, 0.04], [0.005, 0.05], [0.0001, 0.05]], 1.24, 0.852, 1.32, BRASS)]
    o += [b(0.7, 0.2, 0.02, 0, 0.5, 1.002, INK), *[b(0.012, 0.2, 0.03, -0.33 + i * 0.044, 0.5, 1.005, BRASS) for i in range(16)]]
    # Infield: a mirror pond, hedges, trees, a grandstand, flags
    o += [sph(0.62, 0.012, 0.24, 0.85, TURF, 0.02, "#2f7f8c r0.05 m0.2"), sph(0.66, 0.008, 0.28, 0.85, TURF, 0.02, "#d8c48e r0.9")]
    for x, z, h in ((1.18, -0.12, 0.13), (1.26, 0.05, 0.1), (0.5, -0.13, 0.12), (0.42, 0.02, 0.09), (-0.78, -0.12, 0.12), (-1.3, 0.1, 0.1), (-1.24, -0.1, 0.13)):
        o += [cyl(0.012, 0.03, x, TURF, z, "#5a3a20 r0.8"), lathe([[0.0001, 0], [h * 0.36, 0.008], [h * 0.2, h * 0.5], [0.0001, h]], x, TURF + 0.025, z, "#2d6b38 r0.9", sides=9)]
    o += [b(0.36, 0.035, 0.02, x, TURF, z, "#2a5c30 r0.9", r=0.008) for x, z in ((-0.1, 0.15), (0.3, 0.15), (-0.5, 0.15))]
    o += [b(0.4, 0.024 * (i + 1), 0.05, -1.0, TURF, 0.06 - i * 0.05, CREAM) for i in range(4)] + [b(0.44, 0.008, 0.16, -1.0, TURF + 0.155, -0.07, CORAL, turn=[8, 0, 0])] + [cyl(0.006, 0.155, -1.0 + sx * 0.2, TURF, -0.13, BRASS) for sx in (-1, 0, 1)]
    for i, c in enumerate((CORAL, TURQUOISE, GOLD, CORAL, TURQUOISE)):
        o += [cyl(0.004, 0.16, -0.5 + i * 0.2, TURF, -0.17, BRASS), b(0.05, 0.028, 0.002, -0.474 + i * 0.2, TURF + 0.13, -0.17, c)]
    # A winners' ring of roses
    o += [lathe([[0.055, 0], [0.06, 0.012], [0.05, 0.012]], -0.62, TURF, 0.0, "#b8323a r0.8", sides=14)]
    # Oil cups along the far rim
    for i in range(7): o += [cyl(0.03, 0.035, -1.05 + i * 0.35, 1.0, -0.975, BRASS), cyl(0.012, 0.012, -1.05 + i * 0.35, 1.035, -0.975, CORAL)]
    o.append(b(long - 0.1, 0.005, deep - 0.1, 0, 0.992, 0, "#d8efe9 r0.04 a0.07"))
    return prop(o, script="casino/keno_derby")


def windows():
    """Three betting windows in a walnut front."""
    o = [hit(4.4, 1.05, 0.72, 0, 0, 0.36), hit(4.4, 2.0, 0.36, 0, 1.05, 0.18),
         b(4.4, 0.98, 0.6, 0, 0.04, 0.3, WALNUT, r=0.015), b(4.5, 0.045, 0.8, 0, 1.02, 0.4, "marble_green", r=0.015), b(4.4, 0.05, 0.02, 0, 0.88, 0.61, BRASS), b(4.4, 0.62, 0.36, 0, 2.3, 0.18, WALNUT, r=0.015), b(4.3, 1.25, 0.1, 0, 1.06, 0.05, NIGHT)]
    for x in (-2.12, -0.7, 0.7, 2.12): o += [b(0.18, 1.25, 0.36, x, 1.06, 0.18, WALNUT, r=0.02), b(0.02, 1.2, 0.01, x, 1.08, 0.365, BRASS)]
    for x in (-1.4, 1.4):
        o += [b(0.012, 0.92, 0.012, x - 0.55 + i * 0.1, 1.32, 0.34, BRASS) for i in range(12)] + [b(1.24, 0.02, 0.02, x, 1.3, 0.34, BRASS), b(1.24, 0.02, 0.02, x, 1.8, 0.34, BRASS), b(0.3, 0.02, 0.2, x, 1.066, 0.4, BRASS, r=0.008)]
    o += [b(0.012, 0.42, 0.012, -0.55 + i * 0.1, 1.82, 0.34, BRASS) for i in range(12)] + [b(1.24, 0.02, 0.02, 0, 1.8, 0.34, BRASS), b(0.56, 0.34, 0.02, 0, 1.45, 0.36, BRASS, r=0.008), b(0.3, 0.02, 0.2, 0, 1.066, 0.42, BRASS, r=0.008)]
    # Pigeonholes and a lit shade behind each
    for x in (-1.4, 1.4):
        o += [b(0.24, 0.12, 0.1, x - 0.36 + (i % 4) * 0.25, 1.4 + (i // 4) * 0.16, 0.11, "#3a2416 r0.7") for i in range(12)] + [b(0.16, 0.05, 0.02, x - 0.36 + (i % 4) * 0.25, 1.41 + (i // 4) * 0.16, 0.165, ["#e9b9a0 r0.9", "#b7d8c8 r0.9", "#ecd793 r0.9"][i % 3]) for i in range(12)]
        o += [b(0.5, 0.05, 0.05, x, 2.22, 0.2, "#ffdc9a g1.6", r=0.02)]
    return prop(o, script="casino/keno_window")


def dado():
    """Walnut paneling to hip height along the walls, in plan coordinates, with a brass line and small stars."""
    o = []
    for x0, x1, z, face in ((-19.84, -8.0, 14.84, -1), (-19.84, -8.1, -14.84, 1)):
        mid, wide = (x0 + x1) / 2, x1 - x0
        o += [b(wide, 0.82, 0.03, mid, 0.0, z + face * 0.015, WALNUT), b(wide, 0.04, 0.05, mid, 0.82, z + face * 0.025, WALNUT, r=0.01), b(wide, 0.012, 0.012, mid, 0.74, z + face * 0.036, BRASS), b(wide, 0.09, 0.045, mid, 0, z + face * 0.022, INK)]
        o += [starburst(0.13, 0.01, x0 + 0.8 + i * 1.46, 0.31, z + face * 0.036, BRASS) for i in range(8)]
    for z0, z1, x, face in ((11.55, 14.8, -19.84, 1), (-0.9, 3.3, -19.84, 1), (-4.0, -2.3, -19.84, 1), (-14.8, -8.6, -19.84, 1), (-7.3, 1.2, -8.1, -1), (-14.8, -9.5, -8.1, -1)):
        mid, long = (z0 + z1) / 2, z1 - z0
        o += [b(0.03, 0.82, long, x + face * 0.015, 0, mid, WALNUT), b(0.05, 0.04, long, x + face * 0.025, 0.82, mid, WALNUT, r=0.01), b(0.012, 0.012, long, x + face * 0.036, 0.74, mid, BRASS), b(0.045, 0.09, long, x + face * 0.022, 0, mid, INK)]
    return prop(o)


def screen():
    """A room divider of the period: brass poles, floating shelves and enamel boomerangs."""
    o = [hit(2.3, 1.9, 0.12, 0, 0, 0), b(2.3, 0.05, 0.3, 0, 0.0, 0, WALNUT, r=0.01), b(2.3, 0.4, 0.26, 0, 0.05, 0, WALNUT, r=0.015), b(2.2, 0.02, 0.2, 0, 0.45, 0, "#3a2a1c r0.95")]
    o += [cyl(0.02, 1.9, -1.1 + i * 0.44, 0.05, 0, BRASS) for i in range(6)] + [b(2.24, 0.03, 0.05, 0, 1.93, 0, WALNUT, r=0.01)]
    for i, (x, y, c) in enumerate(((-0.88, 1.35, CORAL), (-0.44, 1.0, TURQUOISE), (0.0, 1.45, GOLD), (0.44, 1.05, CORAL), (0.88, 1.4, TURQUOISE), (-0.88, 0.8, GOLD), (0.0, 0.82, TURQUOISE), (0.88, 0.85, GOLD))):
        o.append(prism([[-0.17, 0.16], [-0.1, 0.05], [0, 0.0], [0.1, 0.05], [0.17, 0.16], [0.08, 0.13], [0, 0.11], [-0.08, 0.13]] if i % 2 else [[0.17 * math.cos(a * math.tau / 16) , 0.11 + 0.11 * math.sin(a * math.tau / 16)] for a in range(16)], 0.02, x, y, 0, c))
    for i in range(16): # Snake plants
        x, h = -0.95 + i * 0.127, 0.3 + 0.16 * math.sin(i * 2.3)
        o.append(prism([[-0.022, 0], [0.022, 0], [0.026, h * 0.6], [0.004, h], [-0.02, h * 0.6]], 0.006, x, 0.46, 0.05 * math.cos(i * 1.7), "#3f7a4a r0.6" if i % 3 else "#8aa14e r0.6", turn=[0, i * 47, 6 * math.sin(i)]))
    return prop(o)


PROPS = {
    "casino_keno_parlor": parlor(),
    "casino_keno_desk": desk(),
    **{f"casino_keno_chair_{c}": chair(c) for c in ("red", "teal")},
    "casino_keno_derby": derby(),
    "casino_keno_window": windows(),
    "casino_keno_wire": prop([
        *[b(3.17, 2.12, 0.05, x, 0.89, 0.03, WALNUT, r=0.012) for x in (-3.2, 0, 3.2)], b(9.7, 0.04, 0.16, 0, 0.88, 0.1, WALNUT, r=0.012), b(9.7, 0.02, 0.01, 0, 0.92, 0.178, BRASS), b(9.7, 0.08, 0.1, 0, 3.0, 0.05, WALNUT, r=0.02),
        *[cyl(0.012, 0.07, x, 0.92, 0.12, c, turn=[90, 20 * i, 0]) for i, (x, c) in enumerate(((1.5, "#f4f0e6 r0.9"), (1.56, "#f4f0e6 r0.9"), (1.66, "#e8c25a r0.9"), (-2.0, "#8fd8d0 r0.9"), (-1.1, "#f4f0e6 r0.9")))],
        *[b(0.16, 0.035, 0.06, x, 0.92, 0.11, "#4a4038 r0.95", r=0.01) for x in (-3.9, 0.7, 3.6)], hit(9.6, 2.1, 0.08, 0, 0.9, 0.04)], script="casino/keno_wire"),
    "casino_keno_ticker": prop([
        cyl(0.42, 0.04, 0, 0, 0, BRASS), lathe([[0.17, 0], [0.12, 0.06], [0.07, 0.16], [0.06, 0.7], [0.1, 0.88], [0.2, 0.95], [0.0001, 0.95]], 0, 0.04, 0, WALNUT), cyl(0.46, 0.05, 0, 0.99, 0, WALNUT), cyl(0.32, 0.02, 0, 1.04, 0, BRASS),
        b(0.13, 0.07, 0.11, 0, 1.06, 0, BRASS, r=0.01), cyl(0.09, 0.02, -0.07, 1.07, 0.06, "#efe6cc r0.8"), b(0.64, 0.02, 0.06, 0, 1.053, 0.19, WALNUT, r=0.008), cyl(0.02, 0.1, 0.06, 1.12, 0.02, BRASS), cyl(0.02, 0.1, -0.06, 1.12, 0.02, BRASS),
        lathe([[0.1, 0], [0.13, 0.28], [0.12, 0.28], [0.09, 0.01]], 0.34, 0, 0.2, "#a77c45 r0.9", sides=14), *[tube([[0.34 + 0.05 * math.cos(i), 0.2, 0.2 + 0.05 * math.sin(i)], [0.34 + 0.09 * math.cos(i + 1.4), 0.3, 0.2 + 0.09 * math.sin(i + 1.4)], [0.34 + 0.04 * math.cos(i + 3), 0.24, 0.2 + 0.04 * math.sin(i + 3)]], 0.006, "#efe6cc r0.85", sides=4) for i in range(7)],
        hit(0.36, 1.04, 0.36, 0, 0, 0)], script="casino/keno_ticker"),
    "casino_keno_paddock": prop([
        hit(1.3, 0.98, 0.56, 0, 0, 0), b(1.3, 0.05, 0.58, 0, 0.94, 0, "#8a6a42 r0.8", r=0.01), b(1.2, 0.3, 0.5, 0, 0.62, 0, TEAL, r=0.02), *splayed_legs(1.16, 0.46, 0.63), *[cyl(0.03, 0.03, x, 0.76, 0.25, BRASS, turn=[90, 0, 0]) for x in (-0.3, 0.3)],
        b(1.3, 0.9, 0.03, 0, 0.99, -0.27, WALNUT), *[b(1.1, 0.025, 0.13, 0, y, -0.2, WALNUT) for y in (1.5, 1.72)],
        *[z for i, c in enumerate(("#c22a22", "#f0ead8", "#2350a8", "#eec02e", "#2b8a45", "#1c1a1e", "#e2701f", "#e58ba6", "#35b0a6", "#6b2f86")) for z in (cyl(0.075, 0.075, -0.45 + (i % 5) * 0.1, 1.525 + (i // 5) * 0.22, -0.2, CHROME), cyl(0.068, 0.006, -0.45 + (i % 5) * 0.1, 1.6 + (i // 5) * 0.22, -0.2, c + " r0.2"))],
        cyl(0.07, 0.09, 0.44, 0.99, 0.02, VINYL["cream"]), *[tube([[0.44, 1.0, 0.02], [0.44 + 0.03 * math.cos(i * 2), 1.17, 0.02 + 0.03 * math.sin(i * 2)]], 0.0045, [WALNUT, "#c8452f r0.5", "#2fa39b r0.5"][i], sides=6) for i in range(3)],
        b(0.2, 0.004, 0.14, -0.2, 0.99, 0.17, "#8a8f8a r0.9", turn=[0, 12, 0])],
        models=[{"scene": "res://art/models/horse_statue_01/horse_statue_01.gltf", "at": [0.36, 1.525, -0.2]}], script="casino/keno_paddock"),
    # A desk with a lamp, for somebody with a system. The chair is at the front.
    "casino_keno_bettor": prop([
        hit(1.1, 0.75, 0.56, 0, 0, -0.1), b(1.1, 0.035, 0.6, 0, 0.72, -0.1, WALNUT, r=0.012), b(1.0, 0.13, 0.5, 0, 0.59, -0.1, WALNUT, r=0.01), b(0.86, 0.003, 0.42, 0, 0.755, -0.08, FELT["green"]), *[cyl(0.022, 0.02, x, 0.64, 0.155, BRASS, turn=[90, 0, 0]) for x in (-0.25, 0.25)], *splayed_legs(1.02, 0.52, 0.6),
        cyl(0.13, 0.02, -0.4, 0.755, -0.24, BRASS), cyl(0.014, 0.3, -0.4, 0.77, -0.24, BRASS), lathe([[0.12, 0], [0.1, 0.05], [0.03, 0.1], [0.0001, 0.105]], -0.4, 1.04, -0.24, "#1f7a5a r0.2 g0.35", sides=20), cyl(0.17, 0.008, -0.4, 1.034, -0.24, "#ffd99a g2.2"),
        # Chair
        b(0.44, 0.07, 0.42, 0, 0.42, 0.62, VINYL["red"], r=0.03), b(0.42, 0.3, 0.05, 0, 0.62, 0.84, VINYL["red"], r=0.024, turn=[10, 0, 0]), b(0.44, 0.03, 0.42, 0, 0.4, 0.62, WALNUT, r=0.01), *[tube([[sx * 0.18, 0.41, 0.62 + sz * 0.16], [sx * 0.21, 0, 0.62 + sz * 0.2]], 0.015, WALNUT, sides=6) for sx in (-1, 1) for sz in (-1, 1)], *[tube([[sx * 0.17, 0.42, 0.8], [sx * 0.17, 0.78, 0.86]], 0.013, WALNUT, sides=6) for sx in (-1, 1)],
        hit(0.44, 0.46, 0.42, 0, 0, 0.64), hit(0.42, 0.5, 0.06, 0, 0.46, 0.85)], seats=[{"at": [0, 0.49, 0.6], "yaw": 180, "size": [0.46, 0.95, 0.46]}]),
    "casino_keno_settee": prop([
        hit(1.9, 0.44, 0.64, 0, 0, 0), hit(1.9, 0.44, 0.14, 0, 0.44, -0.28), b(1.9, 0.05, 0.62, 0, 0.23, 0, WALNUT, r=0.02), *[b(0.9, 0.16, 0.6, x, 0.28, 0.02, VINYL["red"], r=0.05) for x in (-0.46, 0.46)], b(1.84, 0.46, 0.14, 0, 0.42, -0.27, VINYL["red"], r=0.06, turn=[-10, 0, 0]),
        *[cyl(0.025, 0.012, -0.75 + i * 0.3, 0.62, -0.19, BRASS, turn=[80, 0, 0]) for i in range(6)], *splayed_legs(1.8, 0.56, 0.24)], seats=[{"at": [x, 0.44, 0.04], "size": [0.85, 0.95, 0.62]} for x in (-0.46, 0.46)]),
    "casino_keno_table": prop([cyl(0.5, 0.025, 0, 0.5, 0, "marble_black"), cyl(0.52, 0.012, 0, 0.495, 0, BRASS), *[tube([[0.05 * math.cos(a), 0.5, 0.05 * math.sin(a)], [0.2 * math.cos(a), 0, 0.2 * math.sin(a)]], 0.014, WALNUT, sides=6) for a in (0.5, 2.6, 4.7)],
        lathe([[0.05, 0], [0.065, 0.025], [0.055, 0.025], [0.045, 0.008], [0.0001, 0.008]], 0.13, 0.525, 0.1, "#2fa39b r0.2", sides=16), hit(0.46, 0.52, 0.46, 0, 0, 0)]),
    "casino_keno_dado": dado(), "casino_keno_screen": screen(),
    "casino_keno_plant": prop([lathe([[0.16, 0], [0.2, 0.3], [0.185, 0.3], [0.17, 0.26], [0.0001, 0.26]], 0, 0.14, 0, TURQUOISE), *[tube([[0.13 * math.cos(a), 0.2, 0.13 * math.sin(a)], [0.17 * math.cos(a), 0, 0.17 * math.sin(a)]], 0.012, WALNUT, sides=6) for a in (0.4, 2.5, 4.6)], hit(0.36, 0.9, 0.36, 0, 0, 0)],
        models=[{"scene": "res://art/models/fern_02/fern_02.gltf", "at": [0, 0.42, 0], "scale": 1.1}]),
    "casino_keno_spike": prop([cyl(0.12, 0.025, 0, 0, 0, "metal_dark"), cyl(0.005, 0.2, 0, 0.02, 0, CHROME)], script="casino/keno_things", merge=True),
    "casino_keno_radio": prop([b(0.34, 0.2, 0.14, 0, 0.01, 0, CORAL, r=0.03), b(0.14, 0.13, 0.01, -0.075, 0.045, 0.069, CREAM, r=0.004), *[b(0.13, 0.004, 0.006, -0.075, 0.055 + i * 0.014, 0.076, "#6a5a40 r0.6") for i in range(8)], cyl(0.035, 0.02, 0.05, 0.05, 0.075, CREAM, turn=[90, 0, 0]), cyl(0.035, 0.02, 0.11, 0.05, 0.075, CREAM, turn=[90, 0, 0]), *[cyl(0.02, 0.015, x, 0, z, INK) for x in (-0.13, 0.13) for z in (-0.04, 0.04)]], script="casino/keno_things"),
    "casino_keno_pencils": prop([cyl(0.075, 0.09, 0, 0, 0, VINYL["teal"])], script="casino/keno_things"),
    "casino_keno_form": prop([], script="casino/keno_things"),
    "casino_keno_litter": prop([], script="casino/keno_things"),
    "casino_keno_binoculars": prop([cyl(0.36, 0.03, 0, 0, 0, "marble_black"), cyl(0.05, 1.3, 0, 0.03, 0, BRASS), cyl(0.07, 0.03, 0, 0.7, 0, WALNUT), sph(0.07, 0.06, 0.07, 0, 1.31, 0, BRASS), hit(0.12, 1.3, 0.12, 0, 0, 0)], script="casino/keno_binoculars"),
}

WEST = -19.84 # The face of the west wall.


def place():
    p = [P("keno_parlor", "casino_keno_parlor", WEST, 8, 90, 0)]
    for i, z in enumerate((6.4, 9.6)):
        p.append(P(f"keno_desk_{i + 1}", "casino_keno_desk", WEST + 2.2, z, 90, 0, at_counter=True, pad=[0, 1.062, 0.0], slope=14.0))
    for row, x in enumerate((-14.5, -12.3)):
        for i, z in enumerate((4.6, 6.3, 9.7, 11.4)):
            p.append(P(f"keno_chair_{row * 4 + i + 1}", f"casino_keno_chair_{'red' if (row + i) % 2 else 'teal'}", x, z, -90, 0, pad=[-0.42, 0.628, 0.14], pad_yaw=0.0))
        for i, z in enumerate((5.45, 10.55)):
            p += [P(f"keno_table_{row * 2 + i + 1}", "casino_keno_table", x + 0.1, z, 0, 0), P(f"keno_pays_{row * 2 + i + 1}", "document", x + 0.06, z - 0.03, -80, 0.528, text="casino_keno/pays")]
    p += [P("keno_runner_note", "document", WEST + 2.1, 10.35, 80, 1.028, text="casino_keno/runner_note"),
          sign("keno_sign", -8.6, 7.6, 90, 2.75, "KENO", 2.2, 0.62, small="A GAME EVERY MINUTE OR SO", both_sides=True, chase=2.0),
          sign("keno_race_sign", -14, 0.35, 0, 2.7, "RACE BOOK", 3.0, 0.66, small="THE DERBY   THREE TRACKS BY WIRE", both_sides=True, chase=2.0, board="#12595c r0.4"),
          P("keno_derby", "casino_keno_derby", -14, -3.6, 0, 0),
          P("keno_wire", "casino_keno_wire", -14.4, -14.84, 0, 0),
          P("keno_window", "casino_keno_window", WEST, -6.3, 90, 0),
          sign("keno_window_sign", WEST + 0.37, -6.3, 90, 2.4, "WIN   PLACE   SHOW", 3.6, 0.4, style="plain", board="#12595c r0.4"),
          P("keno_ticker", "casino_keno_ticker", -9.0, -12.6, -90, 0), P("keno_paddock", "casino_keno_paddock", WEST + 0.34, -1.6, 90, 0),
          P("keno_binoculars", "casino_keno_binoculars", -14, 0.0, 0, 0), P("keno_cooler", "kitchen_water_cooler", -8.4, -5.9, -90, 0),
          P("keno_litter_1", "casino_keno_litter", -17.6, -8.9, 0, 0, what="litter", count=6), P("keno_litter_2", "casino_keno_litter", -17.4, -4.2, 90, 0, what="litter", count=4),
          P("keno_spike", "casino_keno_spike", WEST + 0.62, -4.45, 90, 1.066, what="spike")]
    for i, x in enumerate((-15.7, -12.3)):
        p.append(P(f"keno_settee_{i + 1}", "casino_keno_settee", x, 0.1, 180, 0))
    for i in range(5):
        x, z = -18.0 + i * 1.7, -11.3
        p += [P(f"keno_bettor_{i + 1}", "casino_keno_bettor", x, z, 0, 0)]
        if i in (1, 3): p.append(P(f"keno_form_{i + 1}", "casino_keno_form", x + 0.05, z - 0.04, 4 - i * 3, 0.76, what="form"))
        if i in (0, 2, 4): p.append(P(f"keno_pencils_{i + 1}", "casino_keno_pencils", x + 0.42, z - 0.25, 0, 0.755, what="pencils"))
    p += [P("keno_radio", "casino_keno_radio", -14.28, -11.52, 8, 0.757, what="radio"), P("keno_rules", "document", -11.15, -11.33, -6, 0.76, text="casino_keno/derby_rules")]
    p += [P("keno_dado", "casino_keno_dado", 0, 0, 0, 0), P("keno_screen", "casino_keno_screen", -18.6, 1.2, 0, 0), P("keno_sofa", "casino_keno_settee", -14.2, 14.35, 180, 0),
          P("keno_table_5", "casino_keno_table", -14.2, 13.4, 0, 0), P("keno_plant_1", "casino_keno_plant", -19.2, 14.2, 20, 0), P("keno_plant_2", "casino_keno_plant", -9.0, 14.2, 140, 0), P("keno_plant_3", "casino_keno_plant", -19.2, -14.2, 250, 0)]
    lounge = [Lt("keno_board", WEST + 1.6, 6.4, 3.3, (0.2, 0.2), 1.4, 6.0, WARM, panel=False, rep=(1, 2, 0, 4.0)), Lt("keno_chairs", -13.2, 5.2, 3.45, (0.3, 0.3), 1.4, 7, WARM, rep=(1, 2, 0, 5.6)), Lt("keno_south", -17, 13.4, 3.45, (0.3, 0.3), 1.2, 6.5, ROSE, rep=(2, 1, 6, 0))]
    book = [Lt("keno_table", -15.2, -3.6, 2.9, (0.3, 0.3), 1.5, 6, WARM, rep=(2, 1, 2.4, 0)), Lt("keno_windows", WEST + 1.5, -6.3, 3.3, (0.2, 0.2), 1.4, 6, WARM, panel=False), Lt("keno_paint", WEST + 1.4, -1.4, 3.3, (0.2, 0.2), 1.2, 5, WARM, panel=False),
            Lt("keno_chalk", -17.2, -13.2, 3.4, (0.3, 0.3), 1.4, 6, WARM, rep=(2, 1, 5.6, 0)), Lt("keno_bettors", -13.5, -10.0, 3.4, (0.3, 0.3), 1.1, 6.5, WARM, panel=False), Lt("keno_way", -9.6, -7.4, 3.45, (0.3, 0.3), 0.9, 5.5, SEA)]
    return {"props": on(1, *p), "lights": on(1, *lounge, *book)}


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 62, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("lounge", -9.4, 12.6, 62, -2), view("board", -15.6, 8, 90, 6), view("goose", -17.0, 5.0, 75, 2), view("game", -14.1, 7.55, 90, 5, y=1.95), view("chair", -15.6, 10.4, -150, -25),
    view("desk", -16, 8, 90, 0, station="Generated/Props/KenoDesk1/Station", use=True), view("chair_desk", -16, 8, 90, 0, station="Generated/Props/KenoChair3/Station", use=True),
    view("book", -10.2, -1.0, 40, -6), view("derby", -14, -1.3, 0, -38), view("derby_bet", -14, -1.3, 0, 0, station="Generated/Props/KenoDerby/Station", use=True), view("derby_end", -11.2, -2.6, 65, -28),
    view("race", -14, -2.0, 0, 0, station="Generated/Props/KenoDerby/Station", use=True), view("print", -12.5, -1.9, 0, -48), view("chalk", -13.6, -10.2, 5, 4), view("windows", -16.4, -6.3, 90, -2), view("window_bet", -16.4, -6.3, 90, 0, station="Generated/Props/KenoWindow/Station", use=True), view("paddock", -18.2, -1.6, 90, -18),
    view("paint", -18.2, -1.6, 90, 0, station="Generated/Props/KenoPaddock/Station", use=True), view("bettors", -15.2, -9.7, 25, -25), view("ticker", -10.2, -12.5, -90, -22), view("south", -13, 8.5, 160, -4), view("divider", -16.5, 4.2, 40, -6), view("from_gallery", -5.6, 14.2, 58, 0),
]
