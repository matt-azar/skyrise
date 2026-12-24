"""The moon base's galley and bunk room: supper, coffee, lettuce, records, games, seven bunks and a washroom.

See docs/moon_base.md. What stands still is laid out here, and the scripts in game/props/moon/living_*.gd
add what moves. The pictures come from tools/assets/moon_living.py.
"""
from moon_kit import *

WOOD = "office80_walnut"
CREAM = "#e9ebe5 r0.45"
FRAME = "#5c3d28 r0.55"
S = "moon/living_"


def soft(w, h, d, x, y, z, mat, r=0.05, **k): return b(w, h, d, x, y, z, mat, r=r, **k)


# --- The galley's furniture

def _chair():
    """A pedestal chair. Its shell is made by the script."""
    return prop([
        lathe([(0, 0), (0.22, 0), (0.225, 0.008), (0.2, 0.018), (0.09, 0.034), (0.035, 0.07), (0.028, 0.2), (0.032, 0.34), (0.075, 0.395), (0, 0.4)], 0, 0, 0, CREAM, sides=28),
        hit(0.46, 0.44, 0.46, 0, 0, 0)], script=S + "chair", seats=[{"at": [0, 0.47, 0.02], "size": [0.56, 0.86, 0.56]}])


def oval(a, c, n=40): return [[a * math.cos(math.tau * i / n), c + c * math.sin(math.tau * i / n)] for i in range(n)]


def _table():
    a, c = 1.42, 0.84
    lay = lambda rx, rz, thick, y, mat: prism(oval(rx, rz), thick, 0, y + thick / 2 - rz, 0, mat, turn=[90, 0, 0])
    foot = [lathe([(0, 0), (0.34, 0), (0.35, 0.01), (0.3, 0.026), (0.12, 0.06), (0.055, 0.14), (0.048, 0.4), (0.07, 0.6), (0.2, 0.69), (0, 0.695)], x, 0, 0, CREAM, sides=28) for x in (-0.55, 0.55)]
    return prop(foot + [lay(a, c, 0.012, 0.692, CREAM), lay(a - 0.002, c - 0.002, 0.026, 0.704, WOOD), lay(a + 0.006, c + 0.006, 0.016, 0.708, ALUMINUM),
                        hit(2.3, 0.03, 1.4, 0, 0.7, 0), hit(2.75, 0.03, 0.8, 0, 0.7, 0), hit(0.2, 0.69, 0.2, -0.55, 0, 0), hit(0.2, 0.69, 0.2, 0.55, 0, 0)], script=S + "table")


def _galley():
    """The counter along the west wall. x runs north when it stands there; the wall is at z -0.35."""
    top, front = 0.92, 0.32
    out = [
        b(4.9, 0.09, 0.56, -0.35, 0, -0.06, CHARCOAL), b(4.9, 0.02, 0.62, -0.35, 0.09, -0.02, ALUMINUM), b(4.9, 0.72, 0.02, -0.35, 0.1, -0.33, DECK),
        # The worktop, in pieces round the sink
        soft(2.5, 0.045, 0.7, -1.55, top - 0.045, 0.0, CREAM, 0.012), soft(1.8, 0.045, 0.7, 1.2, top - 0.045, 0.0, CREAM, 0.012), soft(0.62, 0.045, 0.16, 0, top - 0.045, -0.27, CREAM, 0.01), soft(0.62, 0.045, 0.13, 0, top - 0.045, 0.285, CREAM, 0.01),
        b(4.9, 0.016, 0.006, -0.35, top - 0.032, 0.349, ALUMINUM),
        # Sink
        b(0.6, 0.012, 0.42, 0, top - 0.165, 0.01, ALUMINUM), b(0.012, 0.16, 0.42, -0.3, top - 0.165, 0.01, ALUMINUM), b(0.012, 0.16, 0.42, 0.3, top - 0.165, 0.01, ALUMINUM), b(0.6, 0.16, 0.012, 0, top - 0.165, -0.19, ALUMINUM), b(0.6, 0.16, 0.012, 0, top - 0.165, 0.216, ALUMINUM),
        cyl(0.05, 0.004, 0, top - 0.152, 0.01, CHARCOAL),
        # Behind it, tiles of avocado, and under the shelves a lamp
        b(1.28, 0.6, 0.012, 1.42, top, -0.344, AVOCADO), b(2.24, 0.6, 0.012, -1.67, top, -0.344, AVOCADO), b(0.96, 0.24, 0.012, 0, top, -0.344, AVOCADO),
        # The pantry's case
        soft(0.7, 2.12, 0.62, 2.45, 0, 0.0, CREAM, 0.03), soft(0.66, 0.3, 0.02, 2.45, 0.1, 0.312, WOOD, 0.008), b(0.6, 0.07, 0.004, 2.45, 1.94, 0.311, ORANGE),
        hit(5.4, 0.9, 0.62, -0.1, 0, -0.03), hit(0.7, 2.2, 0.64, 2.45, 0, 0), hit(1.28, 0.5, 0.3, 1.42, 1.62, -0.2), hit(2.24, 0.5, 0.3, -1.67, 1.62, -0.2), hit(0.55, 0.55, 0.45, -2.42, 0.92, -0.1),
    ]
    for i in range(8): # Between the doors, lower where the sink hangs down
        x = rn(-2.78 + i * 0.694)
        out.append(b(0.02, 0.63 if abs(x) < 0.32 else 0.77, 0.6, x, 0.1, -0.02, WOOD))
    for i, (x, w) in enumerate((rn(-2.433 + i * 0.694), 0.62) for i in range(7)): # And behind them
        for j in range(int(w / 0.13)):
            px = x - w / 2 + 0.09 + j * 0.135
            tall = 0.14 + 0.05 * ((i + j * 2) % 3)
            col = [MUSTARD, "#e9ebe5 r0.6", RUST, "#8fa392 r0.6", "#c9cdd0 r0.3 m0.7"][(i * 2 + j) % 5]
            out += [cyl(0.105, tall, px, 0.115, -0.02, col), cyl(0.107, 0.05, px, 0.115 + tall * 0.35, -0.02, "#f2ead2 r0.8")]
            if (i + j) % 2 == 0:
                out.append(soft(0.12, 0.1, 0.16, px, 0.115 + tall, -0.03, ["#c89a34 r0.8", "#e9ebe5 r0.6", "#6f7a3a r0.8"][(i + j) % 3], 0.012))
    for x, w in ((1.42, 1.28), (-1.67, 2.24)): # Shelves of canisters over the counter
        out += [soft(w, 0.03, 0.3, x, 1.62, -0.2, WOOD, 0.008), soft(w, 0.03, 0.3, x, 1.98, -0.2, WOOD, 0.008), b(w - 0.1, 0.02, 0.06, x, 1.6, -0.12, "#ffe9c8 r0.5 g1.2"), b(w, 0.02, 0.008, x, 1.67, -0.056, ALUMINUM)]
        n = int(w / 0.16)
        for j in range(n):
            px = x - w / 2 + 0.1 + j * (w - 0.2) / (n - 1)
            tall, col = 0.14 + 0.045 * ((j * 5) % 4), [CREAM, MUSTARD, RUST, AVOCADO][(j * 3) % 4]
            out += [cyl(0.115, tall, px, 1.65, -0.2, col), cyl(0.12, 0.02, px, 1.65 + tall, -0.2, WOOD), b(0.07, 0.04, 0.003, px, 1.65 + tall * 0.4, -0.142, "#f2ead2 r0.8")]
            if j % 3 != 1:
                out.append(soft(0.14, 0.1 + 0.04 * (j % 2), 0.2, px, 2.01, -0.2, [SAGE, "#d8c8a0 r0.8", CREAM][j % 3], 0.012))
        out += [b(0.02, 0.36, 0.28, x + sx * (w / 2 - 0.01), 1.65, -0.2, WOOD) for sx in (-1, 1)]
    return prop(out, script=S + "galley")


def _lettuce():
    out = []
    for x in (-0.74, 0.74):
        out += [b(0.03, 1.72, 0.03, x, 0, -0.12, ALUMINUM), b(0.03, 1.72, 0.03, x, 0, 0.2, ALUMINUM), b(0.026, 0.03, 0.3, x, 0.42, 0.04, ALUMINUM), b(0.026, 0.03, 0.3, x, 1.02, 0.04, ALUMINUM)]
    for y in (0.4, 1.0):
        out += [soft(1.44, 0.1, 0.38, 0, y, 0.04, CREAM, 0.02), b(1.38, 0.004, 0.32, 0, y + 0.0985, 0.04, "#2f2a24 r0.95")]
        out += [soft(1.46, 0.045, 0.32, 0, y + 0.575, 0.06, SAGE, 0.012)]
    out += [cyl(0.03, 0.9, -0.7, 0.45, -0.1, "#e9ebe5 r0.4"), soft(0.5, 0.26, 0.24, 0.35, 0.03, 0.04, SAGE_DARK, 0.03), cyl(0.12, 0.012, 0.35, 0.29, 0.04, ORANGE), soft(0.4, 0.2, 0.24, -0.3, 0.03, 0.04, "#d8c8a0 r0.9", 0.05),
            soft(1.56, 0.1, 0.36, 0, 1.6, 0.0, SAGE, 0.02), hit(1.54, 0.5, 0.36, 0, 0, 0.03), hit(1.54, 0.1, 0.36, 0, 1.0, 0.03), hit(1.54, 1.1, 0.03, 0, 0.5, -0.13), hit(1.54, 0.12, 0.36, 0, 1.58, 0.03)]
    return prop(out, script=S + "lettuce")


def _records():
    """A walnut cabinet with the player on the left, the sleeves on the right and cloth over the speakers."""
    out = [
        b(1.36, 0.02, 0.42, 0, 0.32, 0, WOOD), b(1.36, 0.02, 0.42, 0, 0.66, 0, WOOD), b(0.025, 0.63, 0.44, -0.68, 0.32, 0, WOOD), b(0.025, 0.63, 0.44, 0.68, 0.32, 0, WOOD), b(1.36, 0.62, 0.015, 0, 0.32, -0.21, WOOD),
        b(1.36, 0.63, 0.018, 0, 0.32, 0.212, WOOD), b(0.7, 0.012, 0.4, -0.31, 0.815, 0, "#e9ebe5 r0.4"), b(0.02, 0.27, 0.4, 0.075, 0.68, 0, WOOD),
        soft(0.62, 0.42, 0.012, -0.33, 0.4, 0.222, "#a8804a r0.95", 0.005), soft(0.62, 0.42, 0.012, 0.33, 0.4, 0.222, "#a8804a r0.95", 0.005), b(0.02, 0.52, 0.02, 0, 0.36, 0.224, ALUMINUM),
        hit(1.36, 0.62, 0.44, 0, 0.32, 0), hit(1.3, 0.3, 0.38, 0, 0, 0)]
    for i in range(9):
        out += [b(0.6, 0.004, 0.004, sx * 0.33, 0.43 + i * 0.045, 0.23, "#7d5a30 r0.9") for sx in (-1, 1)]
    for x in (-0.6, 0.6):
        for z in (-0.16, 0.16):
            out += [lathe([(0.012, 0), (0.022, 0.32), (0, 0.32)], x, 0, z, WOOD, sides=12), cyl(0.026, 0.02, x, 0, z, "#a98a4a r0.35 m0.8")]
    out += [cyl(0.03, 0.02, x, 0.827, 0.15, "#2a2d2e r0.5") for x in (0.0, -0.06)]
    return prop(out, script=S + "records")


def _sofa():
    out = [b(1.86, 0.05, 0.74, 0, 0.2, 0.0, WOOD), b(1.86, 0.05, 0.03, 0, 0.23, 0.36, WOOD)]
    for x in (-0.6, 0, 0.6):
        out += [soft(0.6, 0.17, 0.68, x, 0.25, 0.03, "office80_fabric_rust", 0.05), soft(0.59, 0.42, 0.17, x, 0.4, -0.27, "office80_fabric_rust", 0.06, turn=[-12, 0, 0])]
        out += [cyl(0.03, 0.012, x, 0.63, -0.205, "#7d3a1e r0.9", turn=[78, 0, 0])]
    for x in (-0.93, 0.93):
        out += [soft(0.07, 0.05, 0.7, x, 0.55, 0.0, WOOD, 0.02), b(0.04, 0.35, 0.04, x, 0.2, 0.28, WOOD), b(0.04, 0.35, 0.04, x, 0.2, -0.28, WOOD)]
    for x in (-0.8, 0.8):
        out += [lathe([(0.012, 0), (0.024, 0.2), (0, 0.2)], x, 0, z, WOOD, sides=12) for z in (-0.28, 0.3)]
    out += [soft(0.38, 0.36, 0.13, 0.66, 0.41, -0.09, "office80_fabric_mustard", 0.06, turn=[-20, -12, 8]), hit(1.9, 0.4, 0.74, 0, 0, 0), hit(1.9, 0.8, 0.2, 0, 0, -0.28)]
    return prop(out, seats=[{"at": [x, 0.42, 0.06], "size": [0.6, 0.86, 0.72]} for x in (-0.6, 0, 0.6)])


def _low_table():
    return prop([prism(oval(0.3, 0.52), 0.028, 0, 0.366 - 0.52, 0, WOOD, turn=[90, 0, 0]), hit(0.5, 0.03, 0.9, 0, 0.36, 0)] +
                [lathe([(0.01, 0), (0.02, 0.36), (0, 0.36)], x, 0, z, WOOD, sides=12) for x in (-0.15, 0.15) for z in (-0.3, 0.3)] + [hit(0.36, 0.36, 0.66, 0, 0, 0)])


def _checkers():
    return prop([soft(0.78, 0.03, 0.72, 0, 0.695, 0, WOOD, 0.012), soft(0.5, 0.13, 0.46, 0, 0.565, 0, SAGE, 0.02), cyl(0.07, 0.56, 0, 0.02, 0, ALUMINUM), lathe([(0, 0), (0.26, 0), (0.265, 0.008), (0.05, 0.04), (0, 0.045)], 0, 0, 0, CREAM, sides=28),
                 cyl(0.016, 0.006, 0.12, 0.62, 0.232, "#ffb060 r0.4 g2", turn=[90, 0, 0]), b(0.16, 0.05, 0.004, -0.1, 0.605, 0.231, CHARCOAL), hit(0.76, 0.72, 0.7, 0, 0, 0)], script=S + "checkers")


def _stool(color):
    return prop([lathe([(0, 0), (0.17, 0), (0.175, 0.008), (0.05, 0.035), (0.026, 0.08), (0.03, 0.38), (0.13, 0.405), (0, 0.41)], 0, 0, 0, CREAM), lathe([(0, 0), (0.175, 0), (0.19, 0.025), (0.17, 0.055), (0, 0.062)], 0, 0.405, 0, color), hit(0.34, 0.46, 0.34, 0, 0, 0)],
                seats=[{"at": [0, 0.47, 0], "size": [0.44, 0.7, 0.44]}])


def _rug():
    return prop([cyl(2.5, 0.006, 0, 0, 0, "#a84e2a r0.95"), cyl(2.0, 0.008, 0, 0, 0, "#c89a34 r0.95"), cyl(1.5, 0.01, 0, 0, 0, "#e2d4ac r0.95"), cyl(0.9, 0.012, 0, 0, 0, "#6f7a3a r0.95"), cyl(0.4, 0.014, 0, 0, 0, "#a84e2a r0.95")])


# --- The bunk room's

W2 = 1.025 # Half a bunk's module


def _bunk():
    """One level of the bunks, its origin at the middle of the front edge. The mouth is rounded, in two halves."""
    hi, mouth = 1.15, 0.93
    def corner(cx, cy, a0): return arc(cx, cy, 0.12, a0, a0 + 90, 6)
    low, up, mid = 0.28, 1.1, 0.68
    lower = [[-W2, 0], [W2, 0], [W2, mid], [mouth, mid], *[[x, y] for x, y in arc(mouth - 0.12, low + 0.12, 0.12, 0, -90, 6)], *[[x, y] for x, y in arc(-mouth + 0.12, low + 0.12, 0.12, -90, -180, 6)], [-mouth, mid], [-W2, mid]]
    upper = [[-W2, 0], [-mouth, 0], *[[x, y] for x, y in arc(-mouth + 0.12, up - mid - 0.12, 0.12, 180, 90, 6)], *[[x, y] for x, y in arc(mouth - 0.12, up - mid - 0.12, 0.12, 90, 0, 6)], [mouth, 0], [W2, 0], [W2, hi - mid], [-W2, hi - mid]]
    return prop([
        prism(lower, 0.04, 0, 0, 0, CREAM), prism(upper, 0.04, 0, mid, 0, CREAM), b(1.98, 0.27, 0.86, 0, 0, -0.47, CREAM),
        s(0.04, hi, 0.96, -W2 + 0.02, 0, -0.48, CREAM), s(0.04, hi, 0.96, W2 - 0.02, 0, -0.48, CREAM), s(2.05, 0.03, 0.96, 0, hi - 0.03, -0.48, CREAM), b(1.98, hi, 0.03, 0, 0, -0.955, SAGE),
        b(0.42, 0.055, 0.003, -0.62, 0.197, 0.0205, "#d8dad2 r0.5"), b(1.86, 0.012, 0.012, 0, 0.268, 0.022, ORANGE),
        hit(1.98, 0.4, 0.92, 0, 0, -0.45), hit(2.05, hi, 0.03, 0, 0, -0.955)], script=S + "bunk")


def _bunk_frame():
    """What the bunks stand on, what closes the space above them, and the ladders. The origin is the middle of the row."""
    out = [b(8.2, 0.13, 0.9, 0, 0, -0.5, CHARCOAL), s(8.24, 0.42, 0.96, 0, 2.43, -0.48, SAGE), b(8.24, 0.02, 0.02, 0, 2.5, 0.005, ALUMINUM)]
    for x in (-2 * W2, 0, 2 * W2):
        out += [b(0.03, 1.55, 0.03, x + sx * 0.15, 0.12, 0.1, ALUMINUM) for sx in (-1, 1)]
        out += [b(0.3, 0.025, 0.045, x, 0.35 + i * 0.27, 0.1, ORANGE if i == 4 else ALUMINUM) for i in range(5)]
        out += [b(0.03, 0.03, 0.1, x + sx * 0.15, y, 0.055, ALUMINUM) for sx in (-1, 1) for y in (0.3, 1.5)]
    return prop(out)


def _lockers():
    w = 0.46
    out = [s(7 * w + 0.03, 0.1, 0.4, 0, 0, 0, CHARCOAL), b(7 * w + 0.03, 1.86, 0.015, 0, 0.1, -0.2, SAGE_DARK), b(7 * w + 0.03, 0.03, 0.42, 0, 1.94, 0, SAGE), hit(7 * w, 1.95, 0.3, 0, 0, -0.06)]
    out += [b(0.018, 1.86, 0.4, (i - 3.5) * w, 0.1, 0, SAGE) for i in range(8)]
    return prop(out, script=S + "lockers")


def _bicycle():
    return prop([
        soft(0.5, 0.04, 0.1, 0, 0, -0.4, CHARCOAL, 0.015), soft(0.5, 0.04, 0.1, 0, 0, 0.56, CHARCOAL, 0.015), tube([[0, 0.03, -0.4], [0, 0.12, -0.2], [0, 0.3, 0.02], [0, 0.34, 0.2], [0, 0.2, 0.42], [0, 0.04, 0.56]], 0.026, SAGE),
        tube([[0, 0.3, 0.02], [0, 0.6, -0.1], [0, 0.9, -0.19]], 0.022, SAGE), tube([[0, 0.24, 0.36], [0, 0.7, 0.42], [0, 1.02, 0.44]], 0.022, SAGE),
        tube([[-0.24, 1.06, 0.2], [-0.24, 1.08, 0.34], [-0.1, 1.05, 0.43], [0.1, 1.05, 0.43], [0.24, 1.08, 0.34], [0.24, 1.06, 0.2]], 0.013, ALUMINUM), b(0.036, 0.036, 0.12, -0.24, 1.04, 0.2, CHARCOAL), b(0.036, 0.036, 0.12, 0.24, 1.04, 0.2, CHARCOAL),
        soft(0.2, 0.06, 0.26, 0, 0.9, -0.2, "#2a2d2e r0.6", 0.028), soft(0.1, 0.05, 0.16, 0, 0.905, -0.04, "#2a2d2e r0.6", 0.022), tube([[0, 1.02, 0.44], [0, 1.12, 0.49]], 0.012, ALUMINUM),
        tube([[-0.05, 0.34, 0.5], [0, 0.2, 0.42]], 0.012, ALUMINUM), soft(0.03, 0.12, 0.3, 0.075, 0.3, 0.26, ORANGE, 0.012), hit(0.3, 1.05, 0.9, 0, 0, 0.05)], script=S + "bicycle")


def _shower():
    out = [s(1.06, 0.08, 1.0, 0, 0, 0, CREAM), b(0.9, 0.01, 0.84, 0, 0.08, 0, "#8fa392 r0.6"), cyl(0.1, 0.008, 0, 0.088, 0, ALUMINUM), s(1.06, 2.1, 0.03, 0, 0.08, -0.485, "#dfe2dc r0.3"), s(0.03, 2.1, 1.0, -0.515, 0.08, 0, "#dfe2dc r0.3"), s(0.03, 2.1, 1.0, 0.515, 0.08, 0, "#dfe2dc r0.3"), b(1.06, 0.04, 1.0, 0, 2.18, 0, SAGE)]
    out += [b(1.0, 0.004, 0.004, 0, y, -0.469, "#b8c4bc r0.4") for y in (0.5, 0.9, 1.3, 1.7)] + [soft(0.12, 0.05, 0.08, 0.36, 1.0, -0.43, ALUMINUM, 0.01), soft(0.07, 0.03, 0.045, 0.36, 1.05, -0.43, "#e8b0a0 r0.4", 0.012)]
    return prop(out, script=S + "shower")


def _washstand():
    return prop([soft(0.66, 0.05, 0.44, 0, 0.82, 0.0, CREAM, 0.02), lathe([(0.0, 0.0), (0.02, 0.0), (0.12, 0.012), (0.165, 0.05), (0.18, 0.075)], 0, 0.8, 0.03, "#dfe2dc r0.25", sides=28), lathe([(0.176, 0), (0.196, 0), (0.198, 0.01), (0.178, 0.012)], 0, 0.868, 0.03, ALUMINUM, sides=28), cyl(0.34, 0.003, 0, 0.8705, 0.03, "#c4ccc6 r0.2"),
                 soft(0.6, 0.6, 0.34, 0, 0.12, -0.04, SAGE, 0.03), b(0.5, 0.1, 0.28, 0, 0.02, -0.04, CHARCOAL), b(0.03, 0.4, 0.02, 0.38, 0.6, -0.2, ALUMINUM), soft(0.05, 0.36, 0.03, 0.38, 0.62, -0.16, MUSTARD, 0.012), hit(0.66, 0.87, 0.44, 0, 0, 0)], script=S + "washstand")


def _desk():
    return prop([soft(1.3, 0.035, 0.56, 0, 0.715, 0, WOOD, 0.01), b(0.36, 0.13, 0.5, 0.42, 0.585, 0, CREAM), b(0.02, 0.62, 0.03, 0, 0.1, -0.2, ALUMINUM), hit(1.3, 0.05, 0.56, 0, 0.7, 0)] +
                [tube([[x, 0, z * 1.1], [x, 0.7, z * 0.8]], 0.014, ALUMINUM) for x in (-0.58, 0.58) for z in (-0.22, 0.22)] + [tube([[-0.58, 0.12, -0.2], [0.58, 0.12, -0.2]], 0.01, ALUMINUM)])


PROPS = {
    "moon_living_chair": _chair(), "moon_living_table": _table(), "moon_living_galley": _galley(), "moon_living_lettuce": _lettuce(), "moon_living_records": _records(), "moon_living_sofa": _sofa(), "moon_living_low_table": _low_table(),
    "moon_living_checkers": _checkers(), "moon_living_stool": _stool(MUSTARD), "moon_living_rug": _rug(), "moon_living_pendant": prop([], script=S + "pendant"), "moon_living_darts": prop([], script=S + "darts"), "moon_living_cards": prop([], script=S + "cards"),
    "moon_living_picture": prop([], script=S + "picture"), "moon_living_bunk": _bunk(), "moon_living_bunk_frame": _bunk_frame(), "moon_living_lockers": _lockers(), "moon_living_bicycle": _bicycle(), "moon_living_cords": prop([], script=S + "cords"),
    "moon_living_shower": _shower(), "moon_living_washstand": _washstand(), "moon_living_laundry": prop([], script=S + "laundry"), "moon_living_desk": _desk(), "moon_living_lamp": prop([], script=S + "lamp"),
    "moon_living_scale": prop([soft(0.46, 0.08, 0.5, 0, 0, 0.04, CREAM, 0.02), tube([[0, 0.06, -0.2], [0, 1.24, -0.2]], 0.026, ALUMINUM), hit(0.46, 0.06, 0.5, 0, 0, 0.04), hit(0.08, 1.4, 0.06, 0, 0, -0.2)], script=S + "scale"),
    "moon_living_medicine": prop([b(0.5, 0.6, 0.015, 0, -0.3, 0.008, "#d8dad2 r0.5"), b(0.5, 0.015, 0.14, 0, -0.3, 0.07, CREAM), b(0.5, 0.015, 0.14, 0, 0.285, 0.07, CREAM), b(0.5, 0.01, 0.12, 0, 0.03, 0.065, ALUMINUM), b(0.5, 0.01, 0.12, 0, -0.21, 0.065, ALUMINUM), b(0.015, 0.6, 0.14, -0.243, -0.3, 0.07, CREAM), b(0.015, 0.6, 0.14, 0.243, -0.3, 0.07, CREAM)], script=S + "medicine"),
    "moon_living_line": prop([b(0.7, 0.003, 0.05, 0, 0, 0, ORANGE)]),
    "moon_living_board": prop([soft(0.62, 0.5, 0.02, 0, -0.25, 0.012, "#b08a5c r0.95", 0.006), b(0.66, 0.025, 0.028, 0, 0.245, 0.014, WOOD), b(0.66, 0.025, 0.028, 0, -0.27, 0.014, WOOD), b(0.025, 0.54, 0.028, -0.32, -0.27, 0.0141, WOOD), b(0.025, 0.54, 0.028, 0.32, -0.27, 0.0141, WOOD)]),
}


# --- Where everything goes

def pic(id, x, z, yaw, y, picture, width, **k): return P("living_pic_" + id, "moon_living_picture", x, z, yaw, y=y, picture=picture, width=width, **k)


def paper(id, x, z, yaw, y, text, **k): return P("living_paper_" + id, "document", x, z, yaw, y=y, text="moon_living/" + text, **k)


TAPE, PINS = 1, 2
TX, TZ = -11.5, 3.55 # The table


def place():
    chairs = [(1.72, 0, -90), (0.62, -1.12, 0), (-0.12, -1.18, 0), (-0.86, -1.06, 0), (0.62, 1.12, 180), (-0.12, 1.18, 180), (-0.86, 1.06, 180)]
    shells = [("#c89a34", AVOCADO), ("#6f7a3a", MUSTARD)]
    props = [P(f"living_chair_{i + 1}", "moon_living_chair", TX + x, TZ + z, yaw, color=shells[i % 2][0], cushion=shells[i % 2][1]) for i, (x, z, yaw) in enumerate(chairs)]
    north, east, south, west = -0.925, -6.075, 6.85, -17.85
    props += [
        P("living_table", "moon_living_table", TX, TZ), P("living_pendant", "moon_living_pendant", TX - 0.1, TZ, y=2.9), P("living_galley", "moon_living_galley", -17.5, 3.0, 90),
        P("living_lettuce", "moon_living_lettuce", -12.5, 6.62, 180), P("living_records", "moon_living_records", -8.7, -0.68), P("living_sofa", "moon_living_sofa", -6.55, 3.95, -90), P("living_low_table", "moon_living_low_table", -7.72, 3.95),
        P("living_cards", "moon_living_cards", -7.72, 4.1, -80, y=0.38), P("living_checkers", "moon_living_checkers", -7.95, 6.2, 180), P("living_stool_1", "moon_living_stool", -8.75, 6.2), P("living_stool_2", "moon_living_stool", -7.15, 6.2),
        P("living_darts", "moon_living_darts", -15.4, north, y=1.73), P("living_throw_line", "moon_living_line", -15.4, 1.45), P("living_board", "moon_living_board", -10.35, north, y=1.55),
        paper("where", -10.5, north + 0.026, 0, 1.55, "where", standing=True), paper("menu", -10.2, north + 0.026, 0, 1.56, "menu", standing=True), paper("lettuce", -12.9, 6.965, 180, 1.86, "lettuce", standing=True),
        pic("america", -16.75, north, 0, 1.72, "america", 0.5, hung=TAPE), pic("yellowstone", -13.65, north, 0, 1.68, "yellowstone", 0.52), pic("troublesome", -9.2, north, 0, 1.72, "troublesome_moon", 0.36), pic("mister", -8.7, north, 0, 1.72, "mister_moon", 0.36), pic("southern", -8.2, north, 0, 1.72, "southern_moon", 0.36),
        pic("melies", east, 3.95, -90, 1.72, "melies", 1.15), pic("alabama", east, 2.75, -90, 1.7, "alabama_moon", 0.4, hung=TAPE, tilt=1.5), pic("canyon", east, 5.35, -90, 1.7, "canyon", 0.52), pic("eat", west, -0.35, 90, 1.65, "eat", 0.52, hung=TAPE, tilt=-1),
    ]
    # Bunks, from the west: who is below and who above
    row, z = -12.15, -9.88
    props += [P("living_bunk_frame", "moon_living_bunk_frame", row, z)]
    for i, (low, high) in enumerate(((0, 5), (1, 2), (4, 3), (6, 7))):
        x = row + (i - 1.5) * 2 * W2
        props += [P(f"living_bunk_{i * 2 + 1}", "moon_living_bunk", x, z, y=0.13, who=low, closed=low == 6), P(f"living_bunk_{i * 2 + 2}", "moon_living_bunk", x, z, y=1.28, who=high)]
    n, w = -1.075, -17.85
    props += [
        P("living_shower", "moon_living_shower", -17.28, -10.3), P("living_washstand", "moon_living_washstand", -17.6, -6.0, 90), P("living_lockers", "moon_living_lockers", -15.6, -1.3, 180), P("living_laundry", "moon_living_laundry", -16.1, -3.7),
        P("living_desk", "moon_living_desk", -9.3, -1.42, 180), P("living_chair_8", "moon_living_chair", -9.3, -2.15, 180, color="#a84e2a", cushion=MUSTARD), P("living_lamp", "moon_living_lamp", -9.8, -1.3, 200, y=0.75),
        paper("lamb", -9.2, -1.5, 176, 0.754, "lamb"), P("living_bicycle", "moon_living_bicycle", -7.3, -5.4, -90), P("living_cords", "moon_living_cords", east, -4.2, -90, y=1.72),
        P("living_medicine", "moon_living_medicine", east, -9.3, -90, y=1.55), P("living_scale", "moon_living_scale", -6.5, -8.45, -90), paper("eyes", east - 0.004, -7.3, -90, 1.72, "eyes", standing=True), P("living_eye_line", "moon_living_line", -9.4, -7.3, 90),
        P("living_rug", "moon_living_rug", -12.2, -5.9), P("living_chair_9", "moon_living_chair", -12.9, -5.5, 110, color="#6f7a3a", cushion=RUST), P("living_chair_10", "moon_living_chair", -11.4, -5.7, -80, color="#c89a34", cushion=AVOCADO),
        pic("earthrise", -7.75, n, 180, 1.68, "earthrise", 0.62), pic("lassen", -9.3, n, 180, 1.72, "lassen", 0.5, hung=TAPE), pic("canyon_small", -10.6, n, 180, 1.7, "zion", 0.46), pic("moonrise", w, -7.05, 90, 1.7, "card_moonrise", 0.26, hung=TAPE, tilt=2), pic("windsor", w, -4.95, 90, 1.7, "card_windsor", 0.26, hung=TAPE, tilt=-2),
    ]
    lights = [Lt("living_galley_light", -15.6, 1.2, H, (1.2, 0.3), 0.55, 6, TUBE), Lt("living_galley_light_2", -8.4, 1.6, H, (1.2, 0.3), 0.5, 6, LAMP), Lt("living_table_glow", TX, TZ, 1.8, (0.3, 0.3), 0.6, 4, LAMP, panel=False), Lt("living_lettuce_glow", -12.5, 6.4, 1.5, (1.3, 0.1), 0.35, 2.6, "#ffe0ee", panel=False),
              Lt("living_games_glow", -7.6, 5.4, 2.4, (0.3, 0.3), 0.4, 4, LAMP, panel=False), Lt("living_bunks_light", -14.6, -6.0, H, (0.3, 1.2), 0.65, 6.5, LAMP), Lt("living_bunks_light_2", -9.4, -6.0, H, (0.3, 1.2), 0.65, 6.5, LAMP), Lt("living_desk_glow", -9.4, -1.7, 1.3, (0.3, 0.2), 0.35, 3, LAMP, panel=False)]
    return {"props": props, "lights": lights}


P_ = "Generated/Props/"


def V(name, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("galley", -6.5, 0.1, 118, -6), V("table", -9.5, 1.7, 130, -26), V("counter", -14.9, 3.4, 90, -10), V("counter_left", -15.9, 4.7, 90, -18), V("counter_right", -15.9, 1.4, 78, -14), V("place", -11.6, 2.5, 180, -50),
    V("lettuce", -12.5, 5.0, 180, -18), V("records", -8.7, 0.75, 0, -18), V("sofa", -9.4, 2.4, -122, -10), V("checkers", -8.0, 4.9, 180, -35), V("darts", -14.6, 1.1, 18, 0), V("west", -7.2, 5.8, 55, -6),
    V("bunks", -7.0, -2.4, 62, -4), V("bunks_row", -12.2, -6.6, 0, -4), V("bunk_low", -14.0, -8.6, 20, -26), V("bunk_mid", -11.3, -8.5, 8, -10), V("bunk_ivy", -9.0, -8.6, 0, -30), V("wash", -15.2, -6.6, 80, -6), V("lockers", -14.6, -4.6, 196, -6), V("desk", -9.0, -3.4, 178, -14), V("doctor", -8.6, -7.6, -70, -4), V("gym", -9.4, -4.2, -110, -14), V("shower", -16.7, -8.5, 25, -6),
    V("checkers_use", -8.0, 4.9, 180, -35, station=P_ + "LivingCheckers/Station", use=True), V("darts_use", -15.4, 1.1, 0, 0, station=P_ + "LivingDarts/Station", use=True), V("bed_use", -15.2, -8.8, 0, 0, station=P_ + "LivingBunk1/Station", use=True), V("bed_up_use", -13.2, -8.8, 0, 0, station=P_ + "LivingBunk4/Station", use=True), V("bike_use", -8.4, -5.4, -90, 0, station=P_ + "LivingBicycle/Station", use=True),
]
