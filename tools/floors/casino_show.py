"""The Perihelion Room on levels 63 and 64: the stage, its wings and dressing rooms, the tables and the light booth.

The stage is one prop, `show_stage`, whose middle stands under the proscenium at (-14.6, -7.2). Its script
(game/props/casino/show_stage.gd) uses the same measures: the deck is 0.75 high and the opening 8.1 wide.
"""
from casino_kit import *

SX, SZ, DECK = -14.6, -7.2, 0.75
TOP, OLD_CREAM, ROSE_PAPER = 5.2, "#cdbb93 r0.8", "#a85f5c r0.85"
VELVET, BLACK, FLOOR = "#7a1420 r0.9", "#15131a r0.95", "#4a3222 r0.55"
CLOTH, CARD = "#e9dcc2 r0.85", "#f4efe2 r0.7"


def ramp_z(x, z0, z1, y0, y1, width):
    """An unseen slope from (z0, y0) to (z1, y1) to walk on, over steps."""
    run, rise = z1 - z0, y1 - y0
    long, angle, t = math.hypot(run, rise), math.atan2(rise, abs(run)), 0.08
    cy, cz = (y0 + y1) / 2 - t / 2 * math.cos(angle), (z0 + z1) / 2 + math.copysign(t / 2 * math.sin(angle), run)
    return b(width, t, long, x, cy - t / 2, cz, "none", solid=True, turn=[math.degrees(angle) * (1 if run < 0 else -1), 0, 0])


def ramp_x(z, x0, x1, y0, y1, width):
    run, rise = x1 - x0, y1 - y0
    long, angle, t = math.hypot(run, rise), math.atan2(rise, abs(run)), 0.08
    cy, cx = (y0 + y1) / 2 - t / 2 * math.cos(angle), (x0 + x1) / 2 + math.copysign(t / 2 * math.sin(angle), run)
    return b(long, t, width, cx, cy - t / 2, z, "none", solid=True, turn=[0, 0, math.degrees(angle) * (-1 if run < 0 else 1)])


def slab(x0, z0, x1, z1, y0, y1, mat, solid=True):
    return b(x1 - x0, y1 - y0, z1 - z0, (x0 + x1) / 2, y0, (z0 + z1) / 2, mat, solid=solid)


# --- The stage

def stage():
    parts = [slab(-5.25, -7.64, 4.2, 0.2, 0, DECK, FLOOR), slab(-4.05, 0.2, 4.05, 1.3, 0, DECK, FLOOR), slab(4.2, -7.64, 6.45, -2.3, 0, DECK, FLOOR),
             slab(-4.07, 1.3, 4.07, 1.33, 0, DECK - 0.06, "#7c1e26 r0.6", False), slab(-4.1, 1.28, 4.1, 1.36, DECK - 0.07, DECK + 0.005, GOLD, False),
             slab(-4.0, 1.1, 4.0, 1.28, DECK, DECK + 0.02, INK, False)]
    for i in range(9): # Stars along the front of the stage, and hoods over the footlights.
        if i > 1:
            parts.append(starburst(0.19, 0.02, -3.4 + i * 0.85, 0.16, 1.335, GOLD))
    parts.append(slab(-4.0, 1.25, 4.0, 1.29, DECK, DECK + 0.12, "#c9973f r0.35 m0.6", False))
    for k in range(3): # Steps in the wing, going west, and up from the house.
        h = DECK * (k + 1) / 4
        parts += [slab(4.2, -2.28, 5.2125 - k * 0.3375, -0.27, h - DECK / 4, h, "wood", False), slab(-3.9, 1.3, -2.9, 2.3125 - k * 0.3375, h - DECK / 4, h, FLOOR, False),
                  slab(-3.92, 2.3 - k * 0.3375, -2.88, 2.325 - k * 0.3375, h - 0.03, h + 0.003, GOLD, False)]
    parts += [ramp_x(-1.275, 5.55, 4.2, 0, DECK, 2.0), ramp_z(-3.4, 2.65, 1.3, 0, DECK, 1.0)]
    parts += [tube([[4.95, DECK, -2.36], [4.95, DECK + 0.9, -2.36], [6.4, DECK + 0.9, -2.36], [6.4, DECK, -2.36]], 0.02, BRASS), hit(1.5, 0.9, 0.05, 5.68, DECK, -2.36)]
    for i in range(7): # The staircase of light. Its lit fronts are made by the script.
        w, z1 = 3.7 - i * 0.12, -4.9 - i * 0.3
        parts += [slab(-w / 2, -7.0, w / 2, z1, DECK + i * 0.19, DECK + (i + 1) * 0.19, "#1c1a26 r0.3", False), slab(-w / 2, z1 - 0.02, w / 2, z1 + 0.008, DECK + (i + 1) * 0.19 - 0.02, DECK + (i + 1) * 0.19 + 0.002, "#c9973f r0.35 m0.6", False)]
    parts += [ramp_z(0, -4.62, -6.7, DECK, DECK + 1.33, 3.0), hit(3.0, 0.1, 0.35, 0, DECK + 1.23, -6.85)]
    parts += [lathe([[0.33, 0.0], [0.4, 0.004], [0.4, 0.012], [0.33, 0.016]], 0, DECK, -0.85, "#c9973f r0.35 m0.6", 28), cyl(0.68, 0.006, 0, DECK, -0.85, INK)]
    parts += [lathe([[1.46, 0.0], [1.53, 0.0], [1.53, 0.012], [1.46, 0.016]], 0, DECK, -2.95, "#c9973f r0.35 m0.6", 40)]
    for z in (-1.9, -3.4, -5.2): # Pipes in the loft, with lamps on them.
        parts.append(tube([[-5.2, 0, 0], [6.4, 0, 0]], 0.025, "metal_dark", y=6.9, z=z))
        for i in range(5):
            parts.append(cyl(0.2, 0.3, -3.6 + i * 1.8, 6.55, z, "#24242c r0.5", turn=[25, 0, 0]))
    return parts


def arch():
    """The proscenium: three stepped frames, a sunburst over them, borders and legs of black cloth, and a swagged valance."""
    top, full = 5.2, 9.15
    parts = [slab(-5.25, -0.2, -4.05, 0.2, 0, full, TEAL), slab(4.05, -0.2, 5.3, 0.2, 0, full, TEAL), slab(5.3, -0.2, 6.35, 0.2, 2.3, full, TEAL), slab(6.35, -0.2, 6.5, 0.2, 0, full, TEAL),
             slab(-4.05, -0.2, 4.05, 0.2, top, full, TEAL)]
    for i, (out, mat, z) in enumerate(((0.34, GOLD, 0.235), (0.24, CORAL, 0.27), (0.1, "#ecdcb6 r0.5", 0.255))):
        w, h = 4.05 + out, top + out
        for x in (-1, 1):
            parts.append(slab(min(x * 4.05, x * w), 0.19, max(x * 4.05, x * w), z, 0, h, mat, False))
        parts.append(slab(-w, 0.19, w, z, top, h, mat, False))
    for i in range(13): # Rays over the arch.
        a = math.radians(14 + i * 152 / 12)
        r = 2.9 if i % 2 == 0 else 2.2
        n = [math.cos(a + math.pi / 2) * 0.09, math.sin(a + math.pi / 2) * 0.09]
        parts.append(b(2 * r, r, 0.03, 0, 5.6, 0.215, GOLD if i % 2 == 0 else CORAL, shape="prism", points=[[rn(0.9 * math.cos(a) - n[0]), rn(max(0, 0.9 * math.sin(a) - n[1]))], [rn(r * math.cos(a)), rn(r * math.sin(a))], [rn(0.9 * math.cos(a) + n[0]), rn(max(0, 0.9 * math.sin(a) + n[1]))]]))
    parts += [starburst(0.3, 0.03, x, 7.3 - abs(x) * 0.12, 0.22, "#e8b04a r0.3 m0.6") for x in (-4.6, 5.6)]
    parts += [slab(5.24, -0.24, 5.32, 0.24, 0, 2.36, GOLD, False), slab(6.33, -0.24, 6.41, 0.24, 0, 2.36, GOLD, False), slab(5.24, -0.24, 6.41, 0.24, 2.3, 2.38, GOLD, False)]
    for i in range(9): # The valance
        x = -3.6 + i * 0.9
        half = [[0.47 * math.cos(a), 0.62 - 0.62 * math.sin(a)] for a in (math.pi * k / 10 for k in range(11))]
        for drop, mat, z in ((0.0, GOLD, -0.135), (0.05, VELVET, -0.12)):
            parts.append(b(0.94, 0.62, 0.05, x, 4.62 + drop, z, mat, shape="prism", points=[[rn(p), rn(q)] for p, q in half]))
    parts.append(slab(-4.05, -0.17, 4.05, -0.08, 5.15, 5.32, VELVET, False))
    for z in (-2.3, -4.2, -6.5): # Borders hide what is flown.
        parts.append(slab(-5.2, z - 0.02, 5.2, z + 0.02, 4.75, 6.6, BLACK, False))
    for x in (-4.45, 4.45): # Legs hide the wings.
        for z in (-1.15, -4.75, -6.6):
            for i in range(5):
                parts.append(cyl(0.24, 4.6, x - 0.42 + i * 0.21, DECK, z + (0.04 if i % 2 else -0.04), BLACK))
    return parts


# --- The house

def turned(x, z, yaw):
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return lambda px, pz: (x + px * c + pz * s, z - px * s + pz * c)


def chair(x, z, yaw, mat):
    """A tub chair on splayed legs. Its sitter faces +Z before turning. Returns parts and a seat."""
    at, parts = turned(x, z, yaw), []
    def put(w, h, d, px, y, pz, m, r=None, tilt=0, solid=False):
        qx, qz = at(px, pz)
        parts.append(b(w, h, d, qx, y, qz, m, r, [tilt, yaw, 0] if yaw or tilt else None, solid))
    put(0.46, 0.09, 0.44, 0, 0.38, 0.02, mat, 0.035, solid=True)
    put(0.44, 0.34, 0.07, 0, 0.5, -0.215, mat, 0.03, -9)
    put(0.36, 0.02, 0.02, 0, 0.845, -0.245, GOLD, 0.008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, c = at(sx * 0.16, sz * 0.15), at(sx * 0.21, sz * 0.2)
            parts.append(tube([[a[0], 0.39, a[1]], [c[0], 0.0, c[1]]], 0.013, WALNUT, sides=5))
    return parts, {"at": [rn(x), 0.475, rn(z)], "yaw": yaw, "size": [0.48, 1.0, 0.48]}


def table(mat, chairs):
    """A small round table with a cloth, and its chairs."""
    parts = [cyl(0.8, 0.02, 0, 0.72, 0, CLOTH), lathe([[0.42, 0.5], [0.4, 0.74]], 0, 0, 0, CLOTH, 20), cyl(0.05, 0.7, 0, 0.02, 0, BRASS), lathe([[0.26, 0.0], [0.24, 0.02], [0.03, 0.06]], 0, 0, 0, BRASS, 20), hit(0.6, 0.74, 0.6, 0, 0, 0),
             lathe([[0.421, 0.495], [0.418, 0.53]], 0, 0, 0, CORAL, 20)]
    seats = []
    for x, z, yaw in chairs:
        p, q = chair(x, z, yaw, mat)
        parts += p
        seats.append(q)
    return parts, seats


def booth():
    """A half-round banquette around a table, open toward the stage at -Z."""
    parts, seats = [cyl(1.0, 0.025, 0, 0.715, 0, CLOTH), lathe([[0.52, 0.5], [0.5, 0.74]], 0, 0, 0, CLOTH, 24), cyl(0.07, 0.7, 0, 0.02, 0, BRASS), hit(0.8, 0.74, 0.8, 0, 0, 0), lathe([[0.3, 0.0], [0.28, 0.02], [0.04, 0.06]], 0, 0, 0, BRASS, 20)], []
    for i in range(7):
        a = 180 * i / 6 # 0 is east, 90 south.
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        yaw = 180 + (90 - a) # Facing the table.
        solid = True
        parts += [b(0.56, 0.32, 0.52, x * 0.98, 0.0, z * 0.98, INK, None, [0, yaw, 0], True), b(0.56, 0.15, 0.55, x * 0.97, 0.32, z * 0.97, VINYL["red"], 0.05, [0, yaw, 0]),
                  b(0.7, 1.02, 0.14, x * 1.27, 0.0, z * 1.27, VINYL["red"], 0.05, [0, yaw, 0], True), b(0.7, 0.03, 0.16, x * 1.27, 1.02, z * 1.27, GOLD, None, [0, yaw, 0])]
        if i in (1, 3, 5):
            seats.append({"at": [rn(x * 0.95), 0.47, rn(z * 0.95)], "yaw": yaw, "size": [0.6, 1.0, 0.55]})
    return parts, seats


def tiers():
    """Two low steps up toward the back. Origin at the middle of the west side, x -14.6 on the floor."""
    w0, e = -5.25, 4.4
    parts = [slab(w0, 0.8, e, 5.4, 0, 0.14, CARPET_TEAL), slab(w0, 5.4, e, 14.85, 0, 0.28, CARPET_TEAL)]
    parts += [slab(w0, 0.78, e + 0.02, 0.83, 0.1, 0.143, BRASS, False), slab(w0, 5.38, e + 0.02, 5.43, 0.24, 0.283, BRASS, False), slab(e - 0.03, 0.8, e + 0.02, 5.4, 0.1, 0.143, BRASS, False), slab(e - 0.03, 5.4, e + 0.02, 14.85, 0.24, 0.283, BRASS, False)]
    parts += [ramp_z((w0 + e) / 2, 0.4, 0.8, 0, 0.14, e - w0), ramp_z((w0 + e) / 2, 5.0, 5.4, 0.14, 0.28, e - w0), ramp_x(3.1, e + 0.4, e, 0, 0.14, 4.6), ramp_x(10.12, e + 0.65, e, 0, 0.28, 9.4)]
    return parts


def stand():
    """The maitre d's stand, its book on the slope."""
    return [s(0.6, 1.0, 0.42, 0, 0, 0, WALNUT, 0.02), b(0.68, 0.04, 0.5, 0, 1.03, 0, WALNUT, 0.012, [14, 0, 0]), starburst(0.17, 0.02, 0, 0.4, 0.215, GOLD), b(0.62, 0.04, 0.44, 0, 0, 0, BRASS),
            b(0.16, 0.2, 0.03, 0, 0.62, 0.215, WALNUT)]


def fascia():
    """The front of the balcony."""
    parts = [b(11.7, 0.42, 0.08, 0, 3.6, 0, CORAL), b(11.7, 0.03, 0.12, 0, 3.58, 0, GOLD), b(11.7, 0.03, 0.12, 0, 4.0, 0, GOLD), b(11.7, 0.015, 0.02, 0, 3.8, -0.05, BULB)]
    parts += [starburst(0.15, 0.02, -5.2 + i * 1.3, 3.655, -0.055, "#ecdcb6 r0.5", turn=[0, 180, 0]) for i in range(9)]
    return parts


def bar_back():
    """A waiter's station: champagne on ice, glasses and folded napkins."""
    parts = [s(2.4, 0.9, 0.5, 0, 0, 0, WALNUT, 0.02), b(2.5, 0.04, 0.56, 0, 0.9, 0, TERRAZZO)]
    parts += [b(0.7, 0.62, 0.02, -0.77 + i * 0.77, 0.14, 0.255, TURQUOISE, 0.008) for i in range(3)] + [sph(0.04, 0.04, 0.04, -0.5 + i * 0.77, 0.45, 0.275, BRASS, 8) for i in range(3)]
    for x in (-0.8, -0.35):
        parts += [lathe([[0.09, 0.0], [0.12, 0.22], [0.13, 0.23], [0.11, 0.21], [0.0001, 0.16]], x, 0.94, 0, CHROME, 18), lathe([[0.04, 0.0], [0.042, 0.2], [0.016, 0.28], [0.017, 0.36], [0.0001, 0.365]], x + 0.02, 1.02, 0, "#1f3a22 r0.15", 12, turn=[0, 0, -14])]
    for i in range(8):
        parts.append(lathe([[0.03, 0.0], [0.005, 0.008], [0.005, 0.09], [0.022, 0.12], [0.026, 0.2]], 0.15 + (i % 4) * 0.09, 0.94, -0.08 + (i // 4) * 0.12, "#dfeaf0 r0.05 a0.35", 10))
    parts += [prism([[-0.07, 0], [0.07, 0], [0, 0.12]], 0.06, 0.7 + i * 0.16, 0.94, 0.05, CORAL) for i in range(3)]
    return parts


# --- Backstage

def dressing_table():
    """A counter for five, with drawers."""
    parts = [s(8.0, 0.05, 0.6, 0, 0.72, 0, "#ecdcb6 r0.4", 0.015), b(8.0, 0.12, 0.03, 0, 0.6, 0.27, TURQUOISE)]
    parts += [s(0.06, 0.72, 0.5, -3.95 + i * 1.58, 0, 0, TURQUOISE) for i in range(6)] + [sph(0.03, 0.03, 0.03, -3.16 + i * 1.58, 0.65, 0.29, BRASS, 8) for i in range(5)]
    for i in range(5): # Tissues, brushes in a jar, and a postcard at each place.
        x = -3.0 + i * 1.5
        parts += [b(0.2, 0.07, 0.11, x - 0.42, 0.77, -0.12, CORAL if i % 2 else TEAL, 0.01), b(0.08, 0.05, 0.002, x - 0.42, 0.84, -0.12, CARD, turn=[10, 0, 0]), cyl(0.07, 0.1, x + 0.42, 0.77, -0.14, "#dfeaf0 r0.1")]
        parts += [tube([[x + 0.42, 0.79, -0.14], [x + 0.42 + dx, 0.99, -0.14 + dz]], 0.005, m, sides=5) for dx, dz, m in ((0.03, 0.0, WALNUT), (-0.02, 0.02, INK), (0.0, -0.03, CORAL))]
    return parts


def stool():
    return [cyl(0.36, 0.09, 0, 0.42, 0, VINYL["red"], True), cyl(0.37, 0.015, 0, 0.42, 0, BRASS), cyl(0.05, 0.4, 0, 0.02, 0, CHROME), lathe([[0.2, 0.0], [0.19, 0.02], [0.03, 0.05]], 0, 0, 0, CHROME, 18)]


def form():
    """A dressmaker's form with a wooden head, for a gown and a headdress."""
    return [lathe([[0.2, 0.0], [0.19, 0.025], [0.025, 0.06], [0.02, 1.0]], 0, 0, 0, WALNUT, 16), b(0.32, 0.56, 0.22, 0, 0.88, 0, "none", solid=True),
            lathe([[0.085, 0.0], [0.11, 0.1], [0.078, 0.26], [0.108, 0.44], [0.092, 0.53], [0.04, 0.58], [0.036, 0.68]], 0, 0.87, 0, "#e6d6b8 r0.9", 18), sph(0.165, 0.23, 0.19, 0, 1.5, 0, "#d9b98a r0.5", 14)]


def rail_():
    """The quick-change rail, on wheels."""
    return [tube([[-1.0, 0.1, 0], [-1.0, 1.8, 0], [1.0, 1.8, 0], [1.0, 0.1, 0]], 0.018, CHROME), tube([[-1.0, 0.1, -0.28], [-1.0, 0.1, 0.28]], 0.018, CHROME), tube([[1.0, 0.1, -0.28], [1.0, 0.1, 0.28]], 0.018, CHROME),
            tube([[-1.0, 0.14, 0], [1.0, 0.14, 0]], 0.014, CHROME), *[sph(0.08, 0.08, 0.08, x, 0.01, z, INK, 8) for x in (-1.0, 1.0) for z in (-0.28, 0.28)], hit(2.1, 1.5, 0.4, 0, 0, 0)]


def prop_table():
    """A trestle table with a white cloth, and the outline of each thing in tape."""
    top = [s(2.2, 0.04, 0.8, 0, 0.8, 0, "wood"), b(2.24, 0.01, 0.84, 0, 0.84, 0, CLOTH), b(2.24, 0.2, 0.005, 0, 0.65, 0.42, CLOTH)]
    for x in (-0.9, 0.9):
        top += [tube([[x, 0.8, 0], [x, 0.0, -0.33]], 0.02, "wood", sides=5), tube([[x, 0.8, 0], [x, 0.0, 0.33]], 0.02, "wood", sides=5)]
    return top


def hat_shelf():
    return [s(3.6, 0.04, 0.42, 0, 1.02, 0, WALNUT), s(3.6, 0.04, 0.42, 0, 0.35, 0, WALNUT), *[s(0.04, 1.02, 0.4, x, 0, 0, WALNUT) for x in (-1.78, -0.6, 0.6, 1.78)],
            *[b(0.34, 0.2, 0.32, -1.45 + i * 0.42, 0.39, 0, m, 0.01) for i, m in enumerate((CORAL, "#ecdcb6 r0.7", TEAL, PLUM, "#ecdcb6 r0.7", TANGERINE, TEAL, CORAL))], *[b(0.36, 0.04, 0.34, -1.45 + i * 0.42, 0.57, 0, GOLD if i % 3 == 0 else INK) for i in range(8)]]


def hat_stand():
    return [lathe([[0.08, 0.0], [0.075, 0.015], [0.012, 0.03], [0.012, 0.24]], 0, 0, 0, BRASS, 14), sph(0.165, 0.22, 0.18, 0, 0.2, 0, "#d9b98a r0.5", 14)]


def shoe_rack():
    """Heels in five colors, a row for each kind of number."""
    parts = [s(2.0, 0.03, 0.3, 0, y, 0, WALNUT) for y in (0.12, 0.42, 0.72)] + [s(0.04, 0.95, 0.3, x, 0, 0, WALNUT) for x in (-1.0, 1.0)]
    side = [[-0.12, 0], [-0.02, 0], [0.06, 0.05], [0.09, 0.05], [0.1, 0], [0.12, 0], [0.12, 0.1], [0.06, 0.085], [-0.03, 0.03], [-0.11, 0.022]]
    for row, y in enumerate((0.15, 0.45, 0.75)):
        for i in range(8):
            for k in (-0.042, 0.042):
                parts.append(prism(side, 0.055, -0.84 + i * 0.24 + k, y, 0.0, ("#e8b04a r0.25 m0.7", "#c8203a r0.3", "#d5dbe2 r0.25 m0.7", "#2fa39b r0.3", "#1b1b26 r0.3")[(i + row * 2) % 5], turn=[0, 90, 0]))
    return parts


def wig_head():
    return [cyl(0.13, 0.03, 0, 0, 0, WALNUT), cyl(0.07, 0.12, 0, 0.03, 0, "#d9b98a r0.5"), sph(0.165, 0.23, 0.19, 0, 0.12, 0.01, "#d9b98a r0.5", 14)]


def vanity():
    """Dinah Vale's dressing table: kidney-shaped, skirted in satin, with a tray and roses."""
    outline = [[0.72 * math.cos(a), 0.3 * math.sin(a) + 0.3] for a in (2 * math.pi * k / 24 for k in range(24))]
    parts = [s(1.4, 0.72, 0.45, 0, 0, 0, "#e9a9a0 r0.5", 0.12), b(1.5, 0.03, 0.62, 0, 0.72, 0, "#ecdcb6 r0.25", 0.014), b(1.5, 0.05, 0.04, 0, 0.68, 0.29, GOLD, 0.01)]
    parts += [cyl(0.05, 0.68, -0.66 + i * 0.12, 0.0, 0.235, "#f0b8ae r0.45") for i in range(12)]
    parts += [lathe([[0.05, 0.0], [0.07, 0.08], [0.045, 0.2], [0.06, 0.24]], 0.62, 0.75, -0.16, TURQUOISE, 14)]
    for i in range(7): # Roses
        a, r = i * 2.4, 0.05 + 0.02 * (i % 3)
        x, z, y = 0.62 + r * math.cos(a) * 1.6, -0.16 + r * math.sin(a) * 1.3, 1.1 + 0.04 * (i % 3)
        parts += [tube([[0.62, 0.95, -0.16], [x, y, z]], 0.004, "#2c5a30 r0.7", sides=4), sph(0.075, 0.065, 0.075, x, y - 0.02, z, "#c8203a r0.6" if i % 4 else "#f6e9d2 r0.6", 8)]
    return parts


def chaise():
    parts = [s(1.7, 0.14, 0.72, 0, 0.26, 0, VINYL["teal"], 0.05), b(1.66, 0.1, 0.68, 0, 0.38, 0, VINYL["teal"], 0.045), s(1.7, 0.42, 0.14, 0, 0.36, -0.32, VINYL["teal"], 0.05), b(0.2, 0.3, 0.7, -0.8, 0.42, 0, VINYL["teal"], 0.07), b(0.42, 0.13, 0.3, 0.55, 0.49, -0.12, CORAL, 0.06, [-25, 10, 0])]
    return parts + splayed_legs(1.6, 0.66, 0.27)


def screen():
    """A folding screen, with a robe over it."""
    parts = []
    for i, (x, z, yaw) in enumerate(((-0.52, 0.1, 25), (0.0, 0.1, -25), (0.52, 0.1, 25))):
        parts += [b(0.56, 1.7, 0.03, x, 0.05, z, "#12595c r0.6", 0.01, [0, yaw, 0], True), b(0.44, 1.5, 0.036, x, 0.15, z, "#ecdcb6 r0.7", 0.01, [0, yaw, 0]), starburst(0.16, 0.044, x, 0.9 - 0.16 + 0.2, z, CORAL, turn=[0, yaw, 0])]
    return parts + [b(0.4, 0.75, 0.09, -0.52, 1.03, 0.12, "#c8203a r0.4", 0.04, [0, 25, 0])]


def crates():
    """Flats with their backs out, a sandbag, a coil of rope and a costume trunk."""
    parts = []
    for i in range(3):
        z = -0.1 - i * 0.07
        parts += [b(1.5, 2.4, 0.02, 0, 0, z, ("#b7a37c r0.9", "#a8946e r0.9", "#b7a37c r0.9")[i], turn=[-3, 0, 0], solid=i == 0)]
    parts += [b(0.07, 2.4, 0.03, x, 0, -0.07, "wood", turn=[-3, 0, 0]) for x in (-0.7, 0.7)] + [b(1.4, 0.07, 0.03, 0, y, -0.07, "wood", turn=[-3, 0, 0]) for y in (0.1, 1.2)]
    parts += [s(0.9, 0.5, 0.5, -0.1, 0, 0.35, "#1d3550 r0.6", 0.02), *[b(0.05, 0.51, 0.51, x, 0, 0.35, BRASS) for x in (-0.45, 0.25)], b(0.92, 0.02, 0.52, -0.1, 0.36, 0.35, BRASS), b(0.1, 0.09, 0.02, -0.1, 0.32, 0.605, GOLD)]
    parts += [lathe([[0.12, 0.0], [0.16, 0.05], [0.16, 0.12], [0.1, 0.2], [0.03, 0.24], [0.05, 0.28]], 0.65, 0, 0.35, "#b09a70 r0.95", 12)]
    return parts


def callboard():
    return [b(1.3, 0.9, 0.03, 0, -0.45, 0.015, "#a8794a r0.95"), b(1.36, 0.04, 0.05, 0, 0.45, 0.02, WALNUT), b(1.36, 0.04, 0.05, 0, -0.49, 0.02, WALNUT), b(0.04, 0.94, 0.05, -0.67, -0.47, 0.02, WALNUT), b(0.04, 0.94, 0.05, 0.67, -0.47, 0.02, WALNUT),
            b(0.2, 0.26, 0.004, 0.42, 0.08, 0.033, "#f0d98c r0.8", turn=[0, 0, 5]), b(0.24, 0.17, 0.004, 0.4, -0.32, 0.033, CARD, turn=[0, 0, -4]), *[sph(0.02, 0.02, 0.02, x, y, 0.035, CORAL, 6) for x, y in ((0.42, 0.31), (0.4, -0.17), (-0.25, 0.38))]]


# --- The booth

def desk():
    return [s(1.0, 0.95, 0.36, 0, 0, -0.1, WALNUT, 0.02), b(1.0, 0.34, 0.05, 0, 0.95, -0.24, WALNUT, 0.012), b(0.86, 0.7, 0.02, 0, 0.12, 0.085, TEAL, 0.008), b(1.04, 0.05, 0.4, 0, 0, -0.1, INK), hit(1.0, 0.3, 0.2, 0, 0.95, -0.15), starburst(0.16, 0.02, 0, 0.3, 0.1, GOLD)]


def spot():
    """The stand of a follow spot, on three legs."""
    parts = [cyl(0.05, 1.0, 0, 0.12, 0, "metal_dark"), tube([[-0.19, 1.28, 0], [-0.19, 1.12, 0], [0.19, 1.12, 0], [0.19, 1.28, 0]], 0.014, "metal_dark"), hit(0.5, 0.95, 0.5, 0, 0, 0)]
    return parts + [tube([[0, 0.45, 0], [0.42 * math.cos(a), 0.0, 0.42 * math.sin(a)]], 0.017, "metal_dark", sides=6) for a in (math.radians(90 + i * 120) for i in range(3))]


def dimmer():
    return [s(1.1, 1.85, 0.24, 0, 0, 0, "#39424a r0.4 m0.4", 0.02), b(1.0, 1.1, 0.02, 0, 0.7, 0.125, "#1c2228 r0.4", 0.008), b(1.0, 0.45, 0.02, 0, 0.12, 0.125, "#2a323a r0.5", 0.008),
            *[b(0.028, 0.5, 0.006, -0.36 + i * 0.24, 0.96, 0.136, CHROME) for i in range(4)], *[b(0.9, 0.012, 0.008, 0, 0.2 + i * 0.06, 0.134, INK) for i in range(5)], b(1.12, 0.03, 0.26, 0, 1.85, 0, GOLD)]


def tape():
    return [s(0.8, 1.62, 0.46, 0, 0, 0, "#39424a r0.4 m0.4", 0.02), b(0.74, 0.44, 0.02, 0, 1.1, 0.228, "#c9ced2 r0.35 m0.6", 0.01), b(0.74, 0.16, 0.02, 0, 0.93, 0.232, INK, 0.008), b(0.68, 0.62, 0.02, 0, 0.14, 0.228, "#1c2228 r0.6", 0.01),
            *[b(0.6, 0.014, 0.01, 0, 0.22 + i * 0.075, 0.24, CHROME) for i in range(7)], b(0.1, 0.06, 0.04, 0, 1.13, 0.245, CHROME, 0.01), b(0.82, 0.03, 0.48, 0, 1.62, 0, GOLD)]


def pins():
    """The pin rail: a beam on the wall with a rope for everything that flies."""
    return [b(2.2, 0.1, 0.14, 0, 0.95, 0.07, WALNUT), hit(2.2, 1.1, 0.16, 0, 0, 0.08), b(2.2, 0.16, 0.02, 0, 0.75, 0.11, INK), *[cyl(0.03, 0.34, -0.75 + i * 0.5, 0.85, 0.13, "wood") for i in range(4)],
            *[lathe([[0.05, 0.0], [0.09, 0.03], [0.1, 0.12], [0.07, 0.2], [0.05, 0.22]], -0.72 + i * 0.5, 0.42, 0.15, "#b89c6c r0.95", 12) for i in range(4)], b(2.2, 0.12, 0.2, 0, 3.55, 0.1, "metal_dark")]


T2, S2 = table(VINYL["red"], [(-0.62, 0.52, 155), (0.62, 0.52, 205)])
TT, ST = table(VINYL["teal"], [(-0.62, 0.52, 155), (0.62, 0.52, 205)])
T1, S1 = table(VINYL["cream"], [(0, 0.78, 180)])
BO, SB = booth()

PROPS = {
    "casino_show_stage": prop(stage(), script="casino/show_stage", merge=True),
    "casino_show_arch": prop(arch()),
    "casino_show_tiers": prop(tiers(), merge=True),
    "casino_show_fascia": prop(fascia()),
    "casino_show_table": prop(T2, lods=True, script="casino/show_table", seats=S2),
    "casino_show_table_teal": prop(TT, lods=True, script="casino/show_table", seats=ST),
    "casino_show_reserved": prop(T1, script="casino/show_reserved", seats=S1),
    "casino_show_booth": prop(BO, lods=True, script="casino/show_table", seats=SB),
    "casino_show_stand": prop(stand()),
    "casino_show_box": prop([b(0.14, 0.18, 0.03, 0, -0.09, 0.0, BRASS, 0.01), *[b(0.1, 0.006, 0.006, 0, -0.01 + i * 0.016, 0.016, INK) for i in range(5)], sph(0.03, 0.03, 0.02, 0, -0.065, 0.018, CORAL, 10)], script="casino/show_box"),
    "casino_show_waiter": prop(bar_back(), script="casino/show_champagne"),
    "casino_show_counter": prop(dressing_table()),
    "casino_show_stool": prop(stool(), seats=[{"at": [0, 0.51, 0], "size": [0.42, 0.85, 0.42]}]),
    "casino_show_mirror": prop([], script="casino/show_mirror"),
    "casino_show_makeup": prop([], script="casino/show_makeup"),
    "casino_show_form": prop(form(), script="casino/show_form"),
    "casino_show_rail": prop(rail_(), script="casino/show_rail"),
    "casino_show_prop_table": prop(prop_table()),
    "casino_show_toys": prop([], script="casino/show_toys"),
    "casino_show_hat_shelf": prop(hat_shelf()),
    "casino_show_hat": prop(hat_stand(), script="casino/show_hat", merge=True),
    "casino_show_wig": prop(wig_head(), script="casino/show_wig", merge=True),
    "casino_show_vanity": prop(vanity()),
    "casino_show_chaise": prop(chaise(), seats=[{"at": [-0.35, 0.48, 0.05], "size": [0.6, 0.9, 0.6]}, {"at": [0.3, 0.48, 0.05], "size": [0.6, 0.9, 0.6]}]),
    "casino_show_screen": prop(screen()),
    "casino_show_crates": prop(crates()),
    "casino_show_callboard": prop(callboard()),
    "casino_show_star": prop([], script="casino/show_star"),
    "casino_show_desk": prop(desk(), script="casino/show_desk"),
    "casino_show_spot": prop(spot(), script="casino/show_spot", merge=True),
    "casino_show_dimmer": prop(dimmer(), script="casino/show_dimmer"),
    "casino_show_tape": prop(tape(), script="casino/show_tape"),
    "casino_show_ropes": prop(pins(), script="casino/show_ropes"),
}


def doc(id, x, z, y, yaw=0, text="", standing=False):
    return P("show_" + id, "document", x, z, yaw, y, text="casino_show/" + text, **({"standing": True} if standing else {}))


def place():
    main = [P("show_stage", "casino_show_stage", SX, SZ), P("show_arch", "casino_show_arch", SX, SZ), P("show_tiers", "casino_show_tiers", SX, 0), P("show_fascia", "casino_show_fascia", -13.98, 4.0),
            sign("show_sign", SX, SZ + 0.22, 0, 6.05, "Perihelion", 3.4, 1.0, style="neon", font="script"),
            sign("show_tonight", -8.09, 6.6, -90, 1.5, "TONIGHT\nDINAH VALE", 1.2, 0.8, small="AND EVERY NIGHT", chase=2.0)]
    # Tables light up in this order, from the front.
    main += [P("show_table_1", "casino_show_table", -16.7, -3.5), P("show_table_2", "casino_show_table", -11.9, -3.5), P("show_reserved", "casino_show_reserved", -14.3, -3.6)]
    main += [P(f"show_table_{3 + i}", "casino_show_table_teal" if i % 2 else "casino_show_table", x, -0.9) for i, x in enumerate((-18.6, -16.0, -13.3, -10.7))]
    main += [P(f"show_table_{7 + i}", "casino_show_table_teal" if i % 2 else "casino_show_table", x, 2.5, 0, 0.14) for i, x in enumerate((-18.5, -15.9, -13.3))]
    main += [P(f"show_booth_{i + 1}", "casino_show_booth", (-18.1, -14.9, -11.8)[i % 3], 6.9 if i < 3 else 10.9, 0, 0.28, lamp_at=[0, 0.74, 0]) for i in range(6)]
    main += [P("show_stand", "casino_show_stand", -10.75, 3.75, 90, 0.14), doc("book", -10.76, 3.75, 1.232, 90, "seating_book"), P("show_stand_bell", "casino_show_box", -10.52, 3.75, 90, 0.86, lines="seat", count=3, prompt="Ring for a table"),
             P("show_waiter", "casino_show_waiter", -15, 14.5, 180, 0.28), doc("program", -14.0, 14.42, 1.226, 200, "program"), doc("program_seat", -13.98, -3.55, 0.748, 195, "program")]
    # The wing
    main += [P("show_desk", "casino_show_desk", -9.5, -10.6, 90, DECK), P("show_ropes", "casino_show_ropes", -8.1, -13.2, -90, DECK), doc("cues_wing", -8.09, -10.6, DECK + 1.5, -90, "cue_sheet", True)]
    # Backstage
    main += [P("show_rail", "casino_show_rail", -4.6, -5.65, 180), P("show_prop_table", "casino_show_prop_table", -0.6, -5.6, 180), P("show_toys", "casino_show_toys", -0.6, -5.6, 180, 0.85),
             P("show_callboard", "casino_show_callboard", 2.4, -5.08, 180, 1.55), doc("notice", 2.65, -5.13, 1.56, 180, "call_board", True), P("show_crates", "casino_show_crates", 5.0, -5.5, 180),
             P("show_call_passage", "casino_show_box", 1.2, -9.5, 0, 1.45, lines="call", count=4)]
    main += [sign("show_places", 0.3, -5.09, 180, 2.35, "QUIET", 1.1, 0.42, small="WHEN THE RED LAMP IS LIT", style="neon")]
    main += [P("show_counter", "casino_show_counter", -3.6, -14.5)]
    for i in range(5):
        x = -6.6 + i * 1.5
        main += [P(f"show_mirror_{i + 1}", "casino_show_mirror", x, -14.8, 0, 1.3, scrawl=(0 if i == 1 else 3 if i == 3 else -1)), P(f"show_stool_{i + 1}", "casino_show_stool", x, -13.75, 180), P(f"show_makeup_{i + 1}", "casino_show_makeup", x, -14.42, 0, 0.77)]
    main += [P(f"show_form_{i + 1}", "casino_show_form", -7.0 + i * 1.25, -10.35, 180, form=i) for i in range(3)]
    main += [P("show_hat_shelf", "casino_show_hat_shelf", 2.05, -12.4, -90)] + [P(f"show_hat_{i + 1}", "casino_show_hat", 2.05, -13.8 + i * 0.7, -90, 1.06, which=i) for i in range(5)]
    main += [P("show_call_box", "casino_show_box", -2.2, -9.7, 180, 1.45, lines="call", count=4)]
    main += [P(f"show_wig_{i + 1}", "casino_show_wig", x, z, yaw, y, color=c, cut=k) for i, (x, z, yaw, y, c, k) in enumerate(((0.25, -14.55, 0, 0.77, "#7a2a1c", 1), (3.05, -14.55, 20, 0.95, "#e2c27a", 0), (3.5, -14.6, -10, 0.95, "#1c1614", 2)))]
    main += [P("show_tap", "casino_show_tap", -2.0, -11.9), P("show_rug_chorus", "casino_show_rug", -5.0, -12.2), P("show_rug_dinah", "casino_show_rug", 5.2, -12.2, 0, scale=0.75), P("show_shoes", "casino_show_shoes", -7.75, -12.4, 90)]
    PROPS["casino_show_tap"] = prop([b(1.5, 0.05, 1.1, 0, 0, 0, "wood", 0.01), b(1.4, 0.006, 1.0, 0, 0.05, 0, "#8a5a34 r0.35")], script="casino/show_tap")
    PROPS["casino_show_rug"] = prop([b(3.4, 0.012, 2.3, 0, 0, 0, CARPET_TEAL), b(3.5, 0.008, 2.4, 0, 0, 0, GOLD)])
    PROPS["casino_show_shoes"] = prop(shoe_rack())
    # Dinah Vale's room
    main += [P("show_star", "casino_show_star", 4.5, -9.6), P("show_vanity", "casino_show_vanity", 5.3, -14.5), P("show_mirror_dinah", "casino_show_mirror", 5.3, -14.76, 0, 1.36, wide=1.05, high=0.85, room=[2.4, 1.45, 4.4], scrawl=2),
             P("show_stool_dinah", "casino_show_stool", 5.3, -13.7, 180), P("show_makeup_dinah", "casino_show_makeup", 5.2, -14.4, 0, 0.752), P("show_form_dinah", "casino_show_form", 7.2, -13.9, -40, dinah=True),
             P("show_chaise", "casino_show_chaise", 7.35, -11.3, -90), P("show_screen", "casino_show_screen", 3.4, -13.2, 30), P("show_wig_shelf", "casino_show_ledge", 3.3, -14.6),
             doc("telegram_1", 4.75, -14.32, 0.752, 12, "telegram_marlowe"), doc("telegram_2", 5.62, -14.35, 0.752, -20, "telegram_pickett"), doc("telegram_3", 5.02, -14.735, 1.0, 0, "telegram_ivy", True), doc("dinah", 7.3, -11.75, 0.485, -70, "dinah")]
    PROPS["casino_show_ledge"] = prop([s(0.95, 0.03, 0.3, 0, 0.92, 0, WALNUT), b(0.03, 0.14, 0.24, -0.4, 0.78, -0.03, BRASS), b(0.03, 0.14, 0.24, 0.4, 0.78, -0.03, BRASS)])
    # The balcony and the booth
    up = [P("show_booth_desk", "casino_show_desk", SX, 5.15), P("show_spot_1", "casino_show_spot", -17.5, 4.9, which=0), P("show_spot_2", "casino_show_spot", -11.7, 4.9, which=1),
          P("show_dimmer", "casino_show_dimmer", -19.7, 7.2, 90), P("show_tape", "casino_show_tape", -19.6, 9.2, 90), doc("cues_booth", -13.75, 5.1, 0.76, 0, "cue_sheet"), doc("booth_note", -13.5, 5.3, 0.76, 15, "booth_note"), P("show_side_table", "casino_show_side", -13.62, 5.15)]
    PROPS["casino_show_side"] = prop([s(0.6, 0.04, 0.5, 0, 0.715, 0, WALNUT, 0.015), *splayed_legs(0.56, 0.46, 0.72)])
    up += [P(f"show_table_{10 + i}", "casino_show_table_teal" if i % 2 else "casino_show_table", x, z) for i, (x, z) in enumerate(((-16.7, 8.3), (-13.9, 8.3), (-11.2, 8.1)))]
    up += [P(f"show_booth_{7 + i}", "casino_show_booth", x, 12.6) for i, x in enumerate((-17.8, -14.4, -11.0))]
    walls = [wall("show_dressing", [-8, -9.6], [8, -9.6], OLD_CREAM, [door("chorus", 7.0, 0.95, 2.1), door("dinah", 12.5, 0.95, 2.1)], height=3.75), wall("show_divider", [2.4, -15], [2.4, -9.6], OLD_CREAM, height=3.75),
             # Dinah Vale's room is papered in rose, with a lining over the shell's walls.
             *[wall(f"show_rose_{n}", a, c, ROSE_PAPER, thickness=0.04, height=3.75) for n, a, c in (("north", [2.47, -14.83], [7.92, -14.83]), ("east", [7.9, -14.85], [7.9, -9.68]), ("west", [2.5, -14.85], [2.5, -9.68]))],
             wall("show_rose_south", [2.47, -9.7], [7.92, -9.7], ROSE_PAPER, [gap("way", 2.03, 0.97, 2.12)], thickness=0.04, height=3.75)]
    # The shell's outside walls on 64 are bare metal. Up here they are the showroom's, so they get its paper.
    lining = [wall("show_lining_west", [-19.82, -15], [-19.82, 15], PAPER, thickness=0.04, height=TOP), wall("show_lining_south", [-20, 14.82], [-8, 14.82], PAPER, thickness=0.04, height=TOP),
              wall("show_lining_east", [-8.12, 1.3], [-8.12, 15], PAPER, [gap("way", 7.7, 1.24, 2.22)], thickness=0.04, height=TOP)]
    lights = [ # The house, the stage, under the balcony, the wing
        Lt("show_house", -16.6, -2.2, 6.6, (0.3, 0.3), 1.5, 9, WARM, panel=False, rep=(2, 1, 4.6, 0)), Lt("show_house_back", -14.4, 2.2, 6.4, (0.3, 0.3), 1.2, 8, ROSE, panel=False),
        Lt("show_apron", -14.6, -5.4, 6.2, (0.3, 0.3), 1.0, 7, "#ffb27a", panel=False), Lt("show_loft", -14.6, -11.4, 6.0, (0.3, 0.3), 1.0, 8, DUSK, panel=False),
        Lt("show_under", -17.4, 7.6, 3.4, (0.2, 0.2), 0.9, 6, WARM, panel=False, rep=(2, 2, 5.4, 4.6)), Lt("show_aisle", -9.0, 5.4, 3.4, (0.2, 0.2), 0.8, 5, ROSE, panel=False), Lt("show_wing", -9.0, -10.6, 3.6, (0.2, 0.2), 0.8, 5, "#8fb0ff", panel=False),
        # Backstage
        Lt("show_passage", -4.6, -7.6, 3.4, (0.2, 0.2), 1.0, 6, WARM, panel=False, rep=(3, 1, 4.6, 0)), Lt("show_chorus", -6.0, -12.6, 3.35, (0.2, 0.2), 1.1, 6, "#ffd9ae", panel=False, rep=(3, 1, 3.1, 0)), Lt("show_dinah", 5.2, -12.6, 3.35, (0.2, 0.2), 1.1, 6, "#ffc8b0", panel=False)]
    high = [Lt("show_gallery", -17.2, 7.4, 4.6, (0.2, 0.2), 0.8, 7, WARM, panel=False, rep=(2, 2, 5.6, 4.8))]
    return {"props": on(2, *main) + on(3, *up), "walls": on(2, *walls) + on(3, *lining), "lights": on(2, *lights) + on(3, *high)}


def view(name, level, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("house", 63, -12.6, 3.6, 8, 6, 1.8), view("entry", 63, -8.6, 3.4, 60, 2), view("booths", 63, -9.4, 12.8, 50, -4, 1.9), view("under", 63, -12.5, -4.7, 190, 4),
    view("wing", 63, -8.5, -8.0, 40, 4), view("wing_deck", 63, -8.7, -12.0, 120, 0, 2.42), view("on_stage", 63, -14.6, -11.0, 180, 0, 2.42), view("up_stage", 63, -14.6, -8.2, 0, 6, 2.42),
    view("reserved", 63, -13.6, -2.5, 35, -32), view("passage", 63, 6.8, -8.3, 80, -2), view("passage_west", 63, -7.2, -7.6, -75, -4), view("dressing", 63, -1.4, -10.4, 40, -4), view("mirror", 63, -5.1, -13.2, 0, -6), view("hats", 63, -0.6, -12.2, -90, -6),
    view("forms", 63, -4.6, -12.7, 160, -4), view("dinah", 63, 3.4, -10.3, -28, -8), view("star", 63, 4.4, -8.0, 0, 0), view("balcony", 64, -9.4, 8.6, 60, -6), view("booth", 64, -14.6, 7.0, 0, -14), view("booth_west", 64, -16.6, 10.5, 60, -4),
    view("desk", 63, -8.6, -10.6, 90, 0, 2.42, station="Generated/Props/ShowDesk/Station", use=True), view("booth_desk", 64, -14.6, 6.2, 0, 0, station="Generated/Props/ShowBoothDesk/Station", use=True),
] + [
    one for name, cue in (("night_1", 9), ("night_2", 15), ("night_3", 27)) for one in (
        view(name, 64, -14.6, 6.2, 0, 0, station="Generated/Props/ShowBoothDesk/Station", use=True, call=["rehearse", cue]),
        view(name + "_house", 64, -13.2, 1.2, 8, 9, -2.35), view(name + "_stage", 64, -17.2, -7.7, -50, 6, -1.0), view(name + "_wing", 64, -8.9, -11.4, 85, 4, -1.58))
]
