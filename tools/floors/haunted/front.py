"""The front of the Merrow House: clapboards, porch, trim, shutters, sign and door."""
import math

from floor_kit import *

WOOD, IRON, BRASS, SIDING, BOARDS = "haunted_wood", "haunted_iron", "haunted_brass", "haunted_siding", "haunted_boards"
TRIM = "#7f7a6c r0.85"
TRIM_DARK = "#5d584d r0.85"
SHUTTER = "#18211f r0.6"
GOLD = "c9a258"
F = "haunted/front/"
FACE = 7.425 # The outside of the front wall, in the plan.
BOARD = 0.178


def boards(a, b, top, holes, x=lambda at, out, w, h, y, d: None):
    """Lapped clapboards from a to b, leaving out holes of (from, to, bottom, top)."""
    parts, y = [], 0.02
    while y < top:
        cuts = sorted((h[0], h[1]) for h in holes if h[2] < y + BOARD * 0.6 and h[3] > y + BOARD * 0.4)
        at = a
        for p, q in cuts + [(b, b)]:
            if p - at > 0.03:
                parts.append(x((at + p) / 2, 0.012, p - at, BOARD + 0.014, y, 0.012))
            at = max(at, q)
        y += BOARD
    return parts


def south(at, out, w, h, y, d, mat=SIDING): return b(w, h, d, at, y, -out, mat, turn=[6, 0, 0])
def west(at, out, w, h, y, d, mat=SIDING): return b(d, h, w, out, y, at, mat, turn=[0, 0, 6])
def east(at, out, w, h, y, d, mat=SIDING): return b(d, h, w, -out, y, at, mat, turn=[0, 0, -6])


def leaf(w, h):
    """A louvered shutter from its hinge along +x, on the plane z = 0."""
    parts = [b(0.06, h, 0.03, 0.03, 0, 0, SHUTTER), b(0.06, h, 0.03, w - 0.03, 0, 0, SHUTTER)]
    parts += [b(w - 0.12, 0.09, 0.03, w / 2, y, 0, SHUTTER) for y in (0, h * 0.46, h - 0.09)]
    for low, high in ((0.09, h * 0.46), (h * 0.46 + 0.09, h - 0.09)):
        n = int((high - low) / 0.075)
        parts += [b(w - 0.11, 0.075, 0.007, w / 2, low + (i + 0.5) * (high - low) / n - 0.0375, 0, SHUTTER, turn=[32, 0, 0]) for i in range(n)]
    parts += [b(0.09, 0.02, 0.036, 0.04, y, 0, IRON) for y in (0.2, h - 0.22)]
    return parts


def casing(x, low, high, w, hood=True):
    """Trim around a window or door on the front wall: x across, y up, out toward -z."""
    p, q, t = x - w / 2, x + w / 2, 0.12
    parts = [b(t, high - low, 0.045, p - t / 2, low, -0.0225, TRIM), b(t, high - low, 0.045, q + t / 2, low, -0.0225, TRIM),
             b(w + 2 * t, 0.16, 0.05, x, high, -0.025, TRIM)]
    if low % 4 > 0.1:
        parts += [b(w + 2 * t + 0.1, 0.05, 0.12, x, low - 0.05, -0.06, TRIM), b(w + 0.1, 0.09, 0.03, x, low - 0.14, -0.02, TRIM_DARK)]
        parts.append(b(w, 0.035, 0.04, x, (low + high) / 2, -0.004, TRIM)) # The meeting rail.
        parts.append(b(0.025, high - low, 0.03, x, low, -0.002, TRIM))
    if hood:
        parts += [b(w + 2 * t + 0.16, 0.05, 0.15, x, high + 0.16, -0.075, TRIM), b(w + 2 * t + 0.26, 0.03, 0.19, x, high + 0.21, -0.095, TRIM_DARK)]
        parts += [prism([[-0.55, 0], [0.55, 0], [0.4, 0.06], [0.12, 0.13], [0, 0.22], [-0.12, 0.13], [-0.4, 0.06]], 0.05, x, high + 0.24, -0.04, TRIM)]
        parts += [b(0.07, 0.13, 0.1, x + s_ * (w / 2 + 0.06), high + 0.03, -0.05, TRIM_DARK) for s_ in (-1, 1)]
    return parts


GROUND_WINDOWS, UP_WINDOWS = (-9.6, -6.4, -2.4, 2.4, 6.4, 9.6), (-9.6, -6.4, -2.4, 2.4, 6.4, 9.6)


def facade():
    holes = [(x - 0.69, x + 0.69, 0.46, 3.16) for x in GROUND_WINDOWS] + [(-0.69, 0.69, 0, 2.5)]
    holes += [(x - 0.69, x + 0.69, 4.46, 6.86) for x in UP_WINDOWS] + [(-0.69, 0.69, 4, 6.45)]
    parts = boards(-11.98, 11.98, 7.5, holes, south)
    for x in GROUND_WINDOWS:
        parts += casing(x, 0.6, 3.0, 1.15, hood=abs(x) > 4)
    for x in UP_WINDOWS:
        parts += casing(x, 4.6, 6.7, 1.15)
    parts += casing(0, 0, 2.35, 1.15, hood=False) + casing(0, 4, 6.3, 1.15, hood=False)
    for s_ in (-1, 1): # The belt between the storeys, clear of the bridge.
        parts += [b(10.6, 0.2, 0.05, s_ * 6.7, 3.86, -0.03, TRIM), b(10.6, 0.05, 0.12, s_ * 6.7, 4.06, -0.06, TRIM_DARK)]
        parts += [b(0.05, 0.06, 0.05, s_ * (1.5 + i * 0.2), 3.99, -0.075, TRIM) for i in range(52)]
        parts.append(b(0.16, 7.6, 0.07, s_ * 11.87, 0, -0.035, TRIM))
    # The eaves, which stop at the builders' concrete.
    parts += [b(23.9, 0.32, 0.05, 0, 7.02, -0.035, TRIM), b(23.9, 0.09, 0.42, 0, 7.52, -0.21, TRIM), b(23.9, 0.07, 0.5, 0, 7.61, -0.25, TRIM_DARK)]
    for i in range(21):
        x = -11.4 + i * 1.14
        parts += [prism([[0, 0], [0.06, 0.02], [0.1, 0.12], [0.2, 0.2], [0.34, 0.24], [0.36, 0.32], [0, 0.32]], 0.09, x, 7.2, -0.04, TRIM, turn=[0, 90, 0])]
    return parts


def wing(side):
    """One of the walls that run back beside the yard. The origin is its middle, on the wall."""
    turn = west if side < 0 else east
    windows = ((3.2, 1.15), (6.2, 0.9))
    mid = 4.4
    holes = [(z - w / 2 - 0.12 - mid, z + w / 2 + 0.12 - mid, low - 0.14, high + 0.16) for z, w in windows for low, high in ((0.6, 3.0), (4.6, 6.7))]
    if side < 0:
        holes = [h if not (h[2] > 4 and h[0] < -1) else (3.2 - 0.7 - mid, 3.2 + 0.7 - mid, 5.0, 6.8) for h in holes]
    parts = boards(1.4 - mid, 7.4 - mid, 7.5, holes, turn)
    o = -side
    for z, w in windows:
        for low, high in ((0.6, 3.0), (4.6, 6.7)):
            if side < 0 and z == 3.2 and low > 4:
                low, high = 5.1, 6.6
            for e in (-1, 1):
                parts.append(b(0.045, high - low, 0.12, o * 0.022, low, z - mid + e * (w / 2 + 0.06), TRIM))
            parts += [b(0.05, 0.16, w + 0.24, o * 0.025, high, z - mid, TRIM), b(0.12, 0.05, w + 0.34, o * 0.06, low - 0.05, z - mid, TRIM), b(0.15, 0.05, w + 0.4, o * 0.075, high + 0.16, z - mid, TRIM_DARK)]
            parts += [b(0.04, 0.035, w, o * 0.004, (low + high) / 2, z - mid, TRIM), b(0.03, high - low, 0.025, o * 0.002, low, z - mid, TRIM)]
    parts += [b(0.05, 0.2, 5.9, o * 0.03, 3.86, 0, TRIM), b(0.12, 0.05, 5.9, o * 0.06, 4.06, 0, TRIM_DARK), b(0.05, 0.32, 5.9, o * 0.035, 7.02, 0, TRIM), b(0.42, 0.09, 5.9, o * 0.21, 7.52, 0, TRIM), b(0.5, 0.07, 5.9, o * 0.25, 7.61, 0, TRIM_DARK)]
    parts.append(b(0.07, 7.6, 0.16, o * 0.035, 0, 1.5 - mid, TRIM))
    return parts


POST = [[0, 0], [0.085, 0], [0.085, 0.05], [0.06, 0.08], [0.075, 0.12], [0.05, 0.17], [0.062, 0.5], [0.056, 0.95], [0.045, 1.35], [0.07, 1.4], [0.05, 1.46], [0.06, 1.52], [0, 1.52]]
DEEP = 1.55 # How far the porch comes out.


def porch():
    posts = (-3.95, -1.3, 1.3, 3.95)
    z = -DEEP + 0.12
    parts = [b(8.3, 0.014, DEEP, 0, 0, -DEEP / 2, BOARDS), b(8.3, 0.012, 0.06, 0, 0.002, -DEEP - 0.02, TRIM_DARK)]
    for x in posts:
        parts += [s(0.17, 0.72, 0.17, x, 0, z, TRIM), b(0.21, 0.05, 0.21, x, 0.72, z, TRIM), b(0.21, 0.08, 0.21, x, 0, z, TRIM_DARK), lathe(POST, x, 0.77, z, TRIM, sides=14), b(0.15, 0.42, 0.15, x, 2.29, z, TRIM)]
    parts += [b(8.3, 0.2, 0.14, 0, 2.7, z, TRIM), b(8.4, 0.05, 0.22, 0, 2.88, z, TRIM_DARK), b(8.1, 0.05, 0.08, 0, 2.42, z, TRIM)]
    # Spindles between the rail and the beam.
    n = 66
    for i in range(n):
        x = -3.85 + 7.7 * i / (n - 1)
        if min(abs(x - p) for p in posts) > 0.1:
            parts.append(lathe([[0, 0], [0.012, 0], [0.012, 0.03], [0.022, 0.06], [0.01, 0.1], [0.022, 0.15], [0.012, 0.2], [0.012, 0.23], [0, 0.23]], x, 2.47, z, TRIM, sides=6))
    # Brackets: a curl of wood on both sides of each post.
    for x in posts:
        for s_ in (-1, 1):
            if abs(x + s_ * 0.4) > 4.2:
                continue
            curl = [[0, 0], [0.05, 0.05], [0.09, 0.2], [0.2, 0.31], [0.4, 0.36], [0.4, 0.42], [0.12, 0.42], [0, 0.42]]
            parts.append(prism([[s_ * a, c] for a, c in curl], 0.035, x + s_ * 0.075, 2.0, z, TRIM))
            parts.append(tube([[s_ * (0.17 + 0.065 * math.cos(k * 0.6)), 0.27 + 0.065 * math.sin(k * 0.6), 0] for k in range(10)], 0.013, TRIM, x=x + s_ * 0.075, y=1.93, z=z))
            parts.append(sph(0.05, 0.05, 0.05, x + s_ * 0.075 + s_ * 0.17, 2.175, z, TRIM_DARK, sides=8))
    # The roof, its bargeboard of scallops, and a gable over the steps with the moth in it.
    slope = math.degrees(math.atan2(0.42, DEEP + 0.25))
    parts += [b(8.7, 0.05, math.hypot(0.42, DEEP + 0.25), 0, 3.12, -(DEEP + 0.25) / 2, "haunted_slates", turn=[-slope, 0, 0]), b(8.5, 0.02, DEEP, 0, 2.9, -DEEP / 2, BOARDS)]
    edge = [[-4.32, 0.13], [-4.32, 0.05]]
    n = 48
    for i in range(n):
        for a, d in ((0.12, 0.018), (0.5, -0.045), (0.88, 0.018)):
            edge.append([-4.32 + 8.64 * (i + a) / n, 0.05 + d])
    edge += [[4.32, 0.05], [4.32, 0.13]]
    parts.append(prism([[x, y + 0.05] for x, y in edge], 0.025, 0, 2.82, -DEEP - 0.24, TRIM))
    g = -DEEP - 0.2
    parts += [prism([[-1.45, 0], [1.45, 0], [0, 0.78]], 0.06, 0, 2.93, g, TRIM_DARK)]
    for s_ in (-1, 1):
        a = math.degrees(math.atan2(0.78, 1.45))
        parts.append(b(1.76, 0.09, 0.3, s_ * 0.74, 3.32, g + 0.04, TRIM, turn=[0, 0, -s_ * a]))
        for i in range(8):
            t = (i + 0.5) / 8
            parts.append(sph(0.075, 0.1, 0.03, s_ * 1.4 * (1 - t), 2.9 + 0.76 * t, g - 0.05, TRIM, sides=8))
    parts += [lathe([[0, 0], [0.03, 0], [0.035, 0.05], [0.015, 0.09], [0.03, 0.14], [0.008, 0.24], [0, 0.26]], 0, 3.72, g, TRIM, sides=10)]
    parts += [b(2.9, 0.06, 0.1, 0, 2.9, g - 0.02, TRIM)]
    # The moth over the lily.
    for s_ in (-1, 1):
        parts.append(prism([[s_ * a, c] for a, c in ((0.01, 0.12), (0.2, 0.24), (0.42, 0.26), (0.4, 0.16), (0.2, 0.05), (0.01, 0.06))], 0.02, 0, 3.12, g - 0.045, BRASS))
        parts.append(prism([[s_ * a, c] for a, c in ((0.01, 0.07), (0.2, 0.04), (0.24, -0.08), (0.12, -0.13), (0.03, -0.02))], 0.018, 0, 3.14, g - 0.042, BRASS))
    parts += [sph(0.05, 0.28, 0.04, 0, 3.06, g - 0.05, BRASS, sides=10)]
    # Rails on both sides of the way in.
    for s_ in (-1, 1):
        a, c = 1.39, 3.86
        parts += [b(c - a, 0.05, 0.08, s_ * (a + c) / 2, 0.8, z, TRIM), b(c - a, 0.04, 0.05, s_ * (a + c) / 2, 0.12, z, TRIM), hit(c - a, 0.85, 0.08, s_ * (a + c) / 2, 0, z)]
        parts += [lathe([[0, 0], [0.02, 0], [0.02, 0.08], [0.03, 0.18], [0.013, 0.34], [0.024, 0.5], [0.02, 0.56], [0.02, 0.64], [0, 0.64]], s_ * (a + (i + 0.5) * (c - a) / 18), 0.16, z, TRIM, sides=6) for i in range(18)]
    parts += [b(1.0, 0.02, 0.6, 0, 0.012, -0.42, "#3a3226 r1"), b(0.94, 0.004, 0.54, 0, 0.032, -0.42, "#4b4030 r1")]
    return parts


def sign():
    """The painted board that hangs from the porch beam."""
    parts = [b(2.36, 0.46, 0.045, 0, -0.23, 0, "#101513 r0.6")]
    for w, h, y, z in ((2.36, 0.03, 0.2, 0.0), (2.36, 0.03, -0.23, 0.0)):
        parts.append(b(w + 0.04, h, 0.07, 0, y, z, BRASS))
    parts += [b(0.03, 0.46, 0.07, s_ * 1.185, -0.23, 0, BRASS) for s_ in (-1, 1)]
    parts += [tube([[s_ * 0.95, 0.22, 0], [s_ * 0.95, 0.36, 0]], 0.007, IRON) for s_ in (-1, 1)]
    return parts


def lantern():
    """The porch lantern, on a chain. Its glow is baked."""
    parts = [tube([[0, 0.27, 0], [0, 0.62, 0]], 0.006, IRON), lathe([[0, 0], [0.1, 0], [0.1, 0.012], [0.03, 0.03], [0, 0.03]], 0, -0.03, 0, IRON, sides=6),
             lathe([[0, 0], [0.12, 0], [0.035, 0.07], [0.02, 0.1], [0, 0.12]], 0, 0.2, 0, IRON, sides=6)]
    parts += [tube([[math.cos(k * math.pi / 3) * 0.085, 0, math.sin(k * math.pi / 3) * 0.085], [math.cos(k * math.pi / 3) * 0.1, 0.2, math.sin(k * math.pi / 3) * 0.1]], 0.005, IRON, sides=5) for k in range(6)]
    parts.append(lathe([[0.075, 0], [0.09, 0.19]], 0, 0.005, 0, "#ffd9a0 r0.3 g0.5 a0.3", sides=6))
    return parts


PROPS = {
    "haunted_front_facade": prop(facade(), merge=True),
    "haunted_front_wing_west": prop(wing(-1), merge=True),
    "haunted_front_wing_east": prop(wing(1), merge=True),
    "haunted_front_porch": prop(porch(), merge=True),
    "haunted_front_sign": prop(sign(), merge=True),
    "haunted_front_lantern": prop(lantern(), merge=True, script=F + "front_porch_light"),
    "haunted_front_shutter": prop(leaf(0.56, 2.42), merge=True, script=F + "front_leaf"),
    "haunted_front_words": prop([], script=F + "front_words"),
    "haunted_front_door": prop([], script=F + "front_door"),
    "haunted_front_pull": prop([], script=F + "front_bell_pull"),
    "haunted_front_shade": prop([], script=F + "front_shade"),
}

OUT = FACE - DEEP
PLACED = on(1,
    P("front_facade", "haunted_front_facade", 0, FACE), P("front_wing_west", "haunted_front_wing_west", -11.925, 4.4), P("front_wing_east", "haunted_front_wing_east", 11.925, 4.4),
    P("front_porch", "haunted_front_porch", 0, FACE),
    P("front_sign", "haunted_front_sign", 0, OUT - 0.02, y=2.5),
    P("front_sign_words", "haunted_front_words", 0, OUT - 0.05, 180, y=2.59, lines=["MERROW & DAUGHTER", "UNDERTAKERS   EST. 1871"], heights=[0.17, 0.095], color="d8b266"),
    P("front_lantern", "haunted_front_lantern", 0, FACE - 0.72, y=2.27),
    P("front_door", "haunted_front_door", 0, 7.3, 180),
    P("front_pull", "haunted_front_pull", 0.86, FACE - 0.05, 180, y=1.25),
    P("front_hours", "haunted_front_words", -0.98, FACE - 0.035, 180, y=1.72, lines=["Hours", "Day and night"], heights=[0.06, 0.075], color="e2d8bc", font="script"),
)
# Shutters hang on both sides of the ground windows. Two of them never shut properly.
for i, x in enumerate(GROUND_WINDOWS):
    for side, yaw, swing in (("left", 180, -178), ("right", 0, 178)):
        s_ = -1 if side == "left" else 1
        loose = {("left", 1): 6.0, ("right", 5): 8.0, ("right", 3): 4.0}.get((side, i), 0.0)
        PLACED += on(1, P(f"front_shutter_{i + 1}_{side}", "haunted_front_shutter", x + s_ * 0.62, FACE - 0.075, yaw, y=0.59, swing=swing, pair=f"front_{i}", loose=loose))
for i, (x, who) in enumerate(((-9.6, 2), (-6.4, 0), (6.4, 1), (9.6, 0))):
    PLACED += on(2, P(f"front_shade_{i + 1}", "haunted_front_shade", x, 7.4, 180, y=0.62, who=who))

LIGHTS = on(1,
    Lt("front_porch_glow", 0, FACE - 0.72, 2.2, e=0.6, r=5.0, c="#ffb469", panel=False),
    Lt("front_moon_west", -5.5, 2.2, 6.6, e=0.6, r=9, c="#9db6e6", panel=False),
    Lt("front_moon_east", 6.5, 2.2, 6.6, e=0.8, r=9, c="#9db6e6", panel=False),
    Lt("front_low_west", -8.5, 2.6, 2.4, e=0.18, r=5.5, c="#8fa8d8", panel=False),
    Lt("front_low_east", 8.5, 2.6, 2.4, e=0.18, r=5.5, c="#8fa8d8", panel=False),
)
VIEWS = [
    {"name": "haunted_front", "level": 66, "at": [0, 1.67, 1.6], "yaw": 180, "pitch": 8, "fov": 90},
    {"name": "haunted_front_west", "level": 66, "at": [5.5, 1.67, 1.9], "yaw": 125, "pitch": 14, "fov": 85},
]
