"""The interview room, the observation room behind its glass, and Sgt. Dell's canteen."""
from lab_kit import *

S = "secret_lab/talks_"
FLUTE = "#a89a78 r0.5"
SEAT, SEAT_DARK, OLIVE = "#7c6f52 r0.6", "#4c4a40 r0.7", "#6c7058 r0.75"
TILE_WALL = "lab_talks_acoustic"


_kit_b, _kit_cyl = b, cyl


def b(w, h, d, *a, r=None, **k):
    """Rounding costs 300 triangles, so only what is thick enough to show it is round."""
    return _kit_b(w, h, d, *a, r=r if r and min(w, h, d) >= 0.045 and r >= 0.01 else None, **k)


def s(*a, **k):
    return b(*a, solid=True, **k)


def cyl(dia, h, x, y, z, mat, solid=False, turn=None):
    """Narrow bars and feet have few sides."""
    if dia > 0.15:
        return _kit_cyl(dia, h, x, y, z, mat, solid=solid, turn=turn)
    return lathe([[0, 0], [dia / 2, 0], [dia / 2, h], [0, h]], x, y, z, mat, 12 if dia > 0.04 else 8, solid=solid, turn=turn)


def legs(w, d, h, mat=STEEL, dia=0.028):
    return [cyl(dia, h, x * w / 2, 0, z * d / 2, mat) for x in (-1, 1) for z in (-1, 1)] + [cyl(0.036, 0.015, x * w / 2, 0, z * d / 2, RUBBER) for x in (-1, 1) for z in (-1, 1)]


def side_chair(mat=SEAT, z=0.0, turn=0):
    """A steel-tube chair with a padded seat and back, facing +Z, around its seat's middle."""
    flip = -1 if turn else 1
    parts = [s(0.44, 0.05, 0.42, 0, 0.42, z, mat, r=0.02), b(0.4, 0.3, 0.035, 0, 0.6, z - 0.2 * flip, mat, r=0.015, turn=[-8 * flip, 0, 0])]
    for x in (-0.2, 0.2):
        parts.append(tube([[x, 0.0, 0.2 * flip], [x, 0.4, 0.17 * flip], [x, 0.415, 0.1 * flip], [x, 0.415, -0.16 * flip], [x, 0.5, -0.2 * flip], [x, 0.88, -0.25 * flip]], 0.011, ALUMINUM, z=z))
        parts.append(tube([[x, 0.0, -0.22 * flip], [x, 0.41, -0.12 * flip]], 0.011, ALUMINUM, z=z))
        parts += [cyl(0.03, 0.012, x, 0, z + 0.2 * flip, RUBBER), cyl(0.03, 0.012, x, 0, z - 0.22 * flip, RUBBER)]
    return parts


def interview_table():
    parts = [s(2.0, 0.035, 0.9, 0, 0.71, 0, "#8f9378 r0.6", r=0.008), b(2.02, 0.026, 0.92, 0, 0.7145, 0, ALUMINUM, r=0.006),
             b(1.86, 0.07, 0.78, 0, 0.642, 0, SAND, r=0.004), *legs(1.8, 0.72, 0.645, STEEL, 0.045), hit(1.86, 0.6, 0.74, 0, 0.05, 0)]
    for z in (-0.36, 0.36):
        parts.append(b(1.8, 0.02, 0.02, 0, 0.16, z, STEEL))
    # A drawer that was locked and labeled NOTHING, and is.
    parts += [b(0.34, 0.055, 0.012, 0, 0.648, 0.392, "#a8946f r0.45", r=0.003), cyl(0.014, 0.012, 0, 0.67, 0.404, "chrome", turn=[90, 0, 0])]
    # The visitor's chair faces the glass. The colonel's faces the visitor.
    visitor = side_chair("#6f4a3a r0.55", 0.95, 180)
    colonel = side_chair(SEAT_DARK, -0.95)
    for x in (-0.24, 0.24):
        visitor += [tube([[x, 0.42, 0.12], [x, 0.63, 0.14], [x, 0.65, 0.05], [x, 0.65, -0.16], [x, 0.44, -0.18]], 0.011, ALUMINUM, z=0.95), b(0.045, 0.022, 0.26, x, 0.652, 0.9, BAKELITE, r=0.01)]
    return prop(parts + visitor + colonel, script=S + "interview", seats=[
        {"at": [0, 0.47, 0.95], "yaw": 180, "size": [0.56, 0.95, 0.56]}, {"at": [0, 0.47, -0.95], "size": [0.56, 0.95, 0.56]}])


def polygraph():
    return prop([b(0.48, 0.108, 0.4, 0, 0.004, 0, SAND, r=0.012), b(0.32, 0.006, 0.31, 0, 0.1055, 0.03, "#3a3a36 r0.6"), b(0.32, 0.026, 0.045, 0, 0.11, -0.172, IVORY, r=0.006),
                 cyl(0.022, 0.3, 0, -0.03, 0.183, ALUMINUM, turn=[0, 0, 90]), b(0.085, 0.004, 0.33, 0.198, 0.1085, 0.0, IVORY, r=0.0015),
                 *[cyl(0.02, 0.008, x, 0, z, RUBBER) for x in (-0.2, 0.2) for z in (-0.16, 0.16)], hit(0.48, 0.11, 0.4, 0, 0, 0)], script=S + "polygraph")


def deck():
    return prop([b(0.48, 0.145, 0.42, 0, 0.004, 0, "#8d8067 r0.5", r=0.012), b(0.46, 0.006, 0.3, 0, 0.1465, -0.05, "#c3c4be r0.35 m0.6", r=0.002), b(0.15, 0.026, 0.05, 0, 0.15, 0.085, "#d6d6cf r0.3 m0.6", r=0.008),
                 b(0.45, 0.115, 0.006, 0, 0.022, 0.2085, IVORY, r=0.002), *[cyl(0.018, 0.012, x, 0.152, 0.075, "chrome") for x in (-0.1, 0.1)], hit(0.48, 0.15, 0.42, 0, 0, 0)], script=S + "deck")


# --- Chairs for any visitor. The card with the letter comes from the script.
def low_chair():
    return prop([s(0.62, 0.12, 0.6, 0, 0.1, 0, OLIVE, r=0.05), b(0.62, 0.4, 0.12, 0, 0.2, -0.27, OLIVE, r=0.05, turn=[-18, 0, 0]), b(0.5, 0.1, 0.5, 0, 0, 0, "walnut"), hit(0.62, 0.3, 0.14, 0, 0.2, -0.28)],
                script=S + "chair", seats=[{"at": [0, 0.23, 0.03], "size": [0.64, 0.6, 0.62]}])


def stool():
    return prop([cyl(0.36, 0.06, 0, 0.42, 0, "#7a3f34 r0.55", solid=True), cyl(0.375, 0.02, 0, 0.425, 0, "chrome"), cyl(0.05, 0.4, 0, 0.03, 0, STEEL), lathe([[0, 0], [0.19, 0], [0.19, 0.012], [0.05, 0.045], [0, 0.05]], 0, 0, 0, STEEL)],
                script=S + "chair", seats=[{"at": [0, 0.48, 0], "size": [0.42, 0.6, 0.42]}])


def tall_chair():
    parts = [s(0.4, 0.04, 0.38, 0, 0.72, 0, "walnut", r=0.01), b(0.4, 0.07, 0.03, 0, 1.62, -0.2, "walnut", r=0.01)]
    for x in (-0.18, 0.18):
        parts += [b(0.035, 1.72, 0.035, x, 0, -0.19, "walnut", r=0.006), b(0.035, 0.72, 0.035, x, 0, 0.17, "walnut", r=0.006), b(0.022, 0.03, 0.33, x, 0.3, -0.01, "walnut")]
    parts += [b(0.022, 0.86, 0.016, x, 0.76, -0.2, "walnut") for x in (-0.09, 0, 0.09)] + [b(0.34, 0.025, 0.05, 0, 0.32, 0.19, "walnut"), hit(0.4, 0.95, 0.04, 0, 0.76, -0.2)]
    return prop(parts, script=S + "chair", seats=[{"at": [0, 0.77, 0.03], "size": [0.44, 1.2, 0.44]}])


def bench():
    parts = [s(1.15, 0.06, 0.4, 0, 0.42, 0, "#5f6f74 r0.6", r=0.025), b(1.1, 0.03, 0.36, 0, 0.395, 0, STEEL)]
    for x in (-0.48, 0.48):
        parts.append(tube([[x, 0, 0.16], [x, 0.39, 0.13], [x, 0.39, -0.13], [x, 0, -0.16]], 0.013, ALUMINUM))
    return prop(parts, script=S + "chair", seats=[{"at": [-0.28, 0.48, 0], "size": [0.55, 0.6, 0.46]}, {"at": [0.28, 0.48, 0], "size": [0.55, 0.6, 0.46]}])


# --- The observers' room
def booth():
    parts = [s(2.9, 0.035, 0.5, 0, 0.71, 0, "#6f6a58 r0.55", r=0.008), b(2.92, 0.02, 0.52, 0, 0.7175, 0, ALUMINUM, r=0.005), b(2.8, 0.09, 0.02, 0, 0.62, 0.2, SAND),
             b(2.86, 0.6, 0.015, 0, 0.1, -0.2, SAND), *[s(0.03, 0.71, 0.44, x, 0, 0, SAND, r=0.004) for x in (-1.42, -0.5, 0.5, 1.42)]]
    for i in range(3): # Drawers at one end
        parts += [b(0.86, 0.18, 0.014, 0.96, 0.08 + i * 0.2, 0.215, "#c2ad85 r0.45", r=0.004), b(0.12, 0.014, 0.018, 0.96, 0.165 + i * 0.2, 0.228, "chrome", r=0.005)]
    parts.append(hit(0.9, 0.62, 0.42, 0.96, 0.08, 0))
    return prop(parts, script=S + "booth")


def recorder():
    return prop([b(0.6, 0.35, 0.24, 0, 0.006, 0, "#7d8a7c r0.5", r=0.014), b(0.57, 0.225, 0.006, 0, 0.12, 0.1175, "#c3c4be r0.35 m0.6", r=0.002), b(0.57, 0.1, 0.006, 0, 0.016, 0.1175, "#3a3d3a r0.5", r=0.002),
                 *[b(0.03, 0.03, 0.02, x, 0.36, 0, "chrome", r=0.006) for x in (-0.12, 0.12)], tube([[-0.12, 0.37, 0], [-0.1, 0.395, 0], [0.1, 0.395, 0], [0.12, 0.37, 0]], 0.009, BAKELITE), hit(0.6, 0.35, 0.24, 0, 0, 0)], script=S + "recorder")


def typist():
    parts = [b(0.44, 0.13, 0.32, 0, 0.004, 0, "#6d7268 r0.5", r=0.02), b(0.4, 0.06, 0.2, 0, 0.125, -0.05, "#7b8075 r0.5", r=0.018), cyl(0.045, 0.34, 0, 0.022, -0.045, BAKELITE, turn=[0, 0, 90])]
    parts[-1]["at"][1] = 0.03
    parts += [cyl(0.05, 0.03, x, 0.185, -0.045, BAKELITE, turn=[0, 0, 90]) for x in (-0.19, 0.19)]
    for r in range(3): # It has keys, though nobody presses them
        parts += [cyl(0.017, 0.012, (i - 4.5) * 0.034 + r * 0.008, 0.1305, 0.085 + r * 0.026, IVORY) for i in range(10)]
    parts += [b(0.29, 0.02, 0.09, 0, 0.004, -0.2, "#e6dfc9 r0.9"), hit(0.44, 0.17, 0.32, 0, 0, 0)]
    return prop(parts, script=S + "typist")


def swivel():
    parts = [s(0.44, 0.07, 0.42, 0, 0.42, 0, SEAT_DARK, r=0.03), b(0.38, 0.24, 0.05, 0, 0.62, -0.21, SEAT_DARK, r=0.02), tube([[0, 0.42, -0.1], [0, 0.42, -0.25], [0, 0.7, -0.24]], 0.012, STEEL), cyl(0.045, 0.3, 0, 0.12, 0, STEEL)]
    for i in range(5):
        a = math.tau * i / 5
        parts += [tube([[0, 0.12, 0], [math.sin(a) * 0.24, 0.06, math.cos(a) * 0.24]], 0.014, STEEL), sph(0.05, 0.05, 0.05, math.sin(a) * 0.24, 0, math.cos(a) * 0.24, RUBBER, 10)]
    return prop(parts, seats=[{"at": [0, 0.49, 0.02], "size": [0.5, 0.9, 0.5]}])


def tape_rack():
    return prop([s(1.06, 0.02, 0.16, 0, 0, 0, "walnut", r=0.004), b(1.06, 0.2, 0.012, 0, 0.01, -0.074, "walnut"), b(1.06, 0.03, 0.01, 0, 0.012, 0.072, "walnut"), *[b(0.008, 0.12, 0.14, x, 0.01, 0, "walnut") for x in (-0.526, -0.3, -0.1, 0.1, 0.3, 0.526)]], script=S + "tapes")


def cabinets():
    """Low steel cabinets with a flat top along the observers' back wall."""
    parts = [s(1.7, 0.86, 0.36, 0, 0.06, 0, SAND, r=0.008), b(1.64, 0.06, 0.32, 0, 0, 0, DARK), b(1.72, 0.02, 0.38, 0, 0.915, 0, "#6f6a58 r0.55", r=0.005)]
    for i in range(4):
        x = -0.6375 + i * 0.425
        for k in range(3):
            parts += [b(0.41, 0.27, 0.014, x, 0.075 + k * 0.28, 0.182, "#c2ad85 r0.45", r=0.004), b(0.1, 0.034, 0.004, x, 0.27 + k * 0.28, 0.19, PAPER), b(0.12, 0.014, 0.02, x, 0.215 + k * 0.28, 0.194, "chrome", r=0.005)]
    return prop(parts)


# --- The canteen
def counter():
    """Sgt. Dell's counter, 3.9 m of it, with a sink let into the top near its right-hand end."""
    L, METAL = 3.9, "#c3c7c6 r0.28 m0.6"
    sink, w, d = 3.35 - 1.84, 0.34, 0.28 # The middle of the hole, and its size.
    left, right = -L / 2, L / 2
    parts = [s(sink - w / 2 - left, 0.8, 0.6, (left + sink - w / 2) / 2, 0.08, -0.02, "#cfc6ab r0.45"), s(right - sink - w / 2, 0.8, 0.6, (right + sink + w / 2) / 2, 0.08, -0.02, "#cfc6ab r0.45"),
             s(w, 0.6, 0.6, sink, 0.08, -0.02, "#cfc6ab r0.45"), b(w, 0.2, 0.02, sink, 0.68, 0.27, "#cfc6ab r0.45"), b(L - 0.04, 0.08, 0.54, 0, 0, -0.02, DARK)]
    for a, c in ((left - 0.01, sink - w / 2), (sink + w / 2, right + 0.01)):
        parts.append(s(c - a, 0.03, 0.66, (a + c) / 2, 0.87, 0, METAL, r=0.004))
    parts += [s(w, 0.03, 0.33 - d / 2, sink, 0.87, k * (0.33 + d / 2) / 2, METAL) for k in (-1, 1)]
    for k in (-1, 1): # The basin's sides
        parts += [b(w, 0.19, 0.006, sink, 0.69, k * d / 2, "#aeb3b2 r0.3 m0.6"), b(0.006, 0.19, d, sink + k * w / 2, 0.69, 0, "#aeb3b2 r0.3 m0.6")]
    parts += [b(w, 0.008, d, sink, 0.682, 0, "#9da2a1 r0.35 m0.6"), cyl(0.045, 0.004, sink, 0.69, 0, DARK), b(L + 0.02, 0.1, 0.02, 0, 0.9, -0.32, METAL, r=0.004)]
    parts += [b(0.05, 0.7, 0.012, left + 0.05 + i * 0.095, 0.14, 0.288, FLUTE, r=0.005) for i in range(41)]
    parts += [cyl(0.025, L - 0.1, 0, 0.8 - (L - 0.1) / 2, z, "chrome", turn=[0, 0, 90]) for z in (0.37, 0.44)]
    parts += [b(0.02, 0.05, 0.18, left + 0.3 + i * 0.82, 0.75, 0.37, "chrome", r=0.004) for i in range(5)]
    return prop(parts)


def shelf():
    parts = [s(2.2, 0.03, 0.26, 0, 0, 0, "#c3c7c6 r0.25 m0.8", r=0.006)]
    parts += [prism([[0, 0], [0.012, 0], [0.012, 0.16], [0, 0.16]], 0.24, x, -0.16, 0, STEEL) for x in (-0.95, 0, 0.95)]
    tins = (("#b03a26", 0.1, 0.13), ("#d8b04a", 0.09, 0.11), ("#4d6a58", 0.12, 0.16), ("#c8bfa4", 0.1, 0.12), ("#8c4a3a", 0.08, 0.1), ("#3f5468", 0.11, 0.15))
    x = 0.2
    for i, (c, d, h) in enumerate(tins * 2):
        x += d / 2
        if x < 1.05:
            parts += [cyl(d, h, x, 0.03, 0.01 * (-1) ** i, f"{c} r0.5"), cyl(d + 0.004, 0.006, x, 0.03 + h, 0.01 * (-1) ** i, "chrome"), cyl(d + 0.003, h * 0.4, x, 0.03 + h * 0.3, 0.01 * (-1) ** i, "#efe6cc r0.8")]
        x += d / 2 + 0.015
    return prop(parts)


def table(w, d, top="#8fa08c r0.4"):
    return [s(w, 0.03, d, 0, 0.705, 0, top, r=0.01), b(w + 0.016, 0.022, d + 0.016, 0, 0.709, 0, ALUMINUM, r=0.006), cyl(0.07, 0.68, 0, 0.03, 0, "chrome"), lathe([[0, 0], [0.24, 0], [0.24, 0.012], [0.06, 0.05], [0, 0.055]], 0, 0, 0, STEEL), hit(w * 0.5, 0.6, d * 0.5, 0, 0.1, 0)]


def eating_table():
    parts = table(0.8, 1.2) + [b(0.14, 0.09, 0.05, -0.02, 0.735, 0, "chrome", r=0.01), b(0.12, 0.1, 0.03, -0.02, 0.745, 0, "#f1ede0 r0.9")]
    for x, c in ((0.07, "#f2f0e8 r0.3"), (0.115, "#5a4636 r0.3")):
        parts += [lathe([[0, 0], [0.018, 0], [0.014, 0.05], [0, 0.052]], x, 0.735, 0.01, c, 12), lathe([[0.0145, 0.05], [0.015, 0.062], [0, 0.068]], x, 0.735, 0.01, "chrome", 12)]
    parts += [lathe([[0, 0], [0.026, 0], [0.028, 0.09], [0.012, 0.12], [0.007, 0.16], [0, 0.161]], 0.16, 0.735, -0.02, "#b3281e r0.35", 14)]
    return prop(parts)


def card_table():
    parts = [s(0.84, 0.03, 0.84, 0, 0.7, 0, "walnut", r=0.012), b(0.76, 0.004, 0.76, 0, 0.7305, 0, "#3f5a48 r0.95"), hit(0.7, 0.62, 0.7, 0, 0.06, 0)]
    for x in (-1, 1):
        for z in (-1, 1):
            parts.append(tube([[x * 0.37, 0, z * 0.37], [x * 0.34, 0.7, z * 0.34]], 0.014, STEEL))
    return prop(parts, script=S + "cards")


def cart():
    parts = [s(0.74, 0.02, 0.42, 0, 0.84, 0, "#c3c7c6 r0.25 m0.8", r=0.006), b(0.7, 0.016, 0.38, 0, 0.3, 0, "#c3c7c6 r0.25 m0.8"), hit(0.7, 0.5, 0.38, 0, 0.3, 0)]
    for x in (-0.34, 0.34):
        for z in (-0.18, 0.18):
            parts += [cyl(0.02, 0.8, x, 0.06, z, "chrome"), cyl(0.07, 0.025, x, 0.024, z, RUBBER, turn=[0, 0, 90])]
    parts += [b(0.2, 0.05, 0.28, -0.17 + i * 0.02, 0.316 + i * 0.05, 0, c, r=0.004) for i, c in enumerate(("#e9e4d4 r0.9", "#dcd6c4 r0.9", "#e9e4d4 r0.9"))]
    parts += [lathe([[0, 0], [0.09, 0], [0.11, 0.14], [0, 0.142]], 0.17, 0.316, 0, "#a9afae r0.35 m0.8", 20)]
    return prop(parts)


def snackery():
    return prop([s(0.8, 1.72, 0.58, 0, 0.06, 0.0, "#8f3a2c r0.4", r=0.03), b(0.74, 0.06, 0.52, 0, 0, 0, DARK), b(0.76, 0.02, 0.02, 0, 1.3, 0.295, "chrome", r=0.004), b(0.7, 0.28, 0.004, 0, 0.12, 0.292, "#7a3024 r0.4", r=0.001)], script=S + "vending")


def cork():
    return prop([b(1.2, 0.74, 0.02, 0, -0.37, 0, "school_cork"), *[b(1.26, 0.03, 0.035, 0, y, 0.006, "walnut", r=0.006) for y in (-0.4, 0.37)], *[b(0.03, 0.74, 0.035, x, -0.37, 0.006, "walnut", r=0.006) for x in (-0.615, 0.615)],
                 *[sph(0.014, 0.014, 0.014, x, y, 0.026, c, 8) for x, y, c in ((-0.42, 0.245, "#a03028 r0.3"), (-0.13, 0.275, "#c8902c r0.3"), (0.13, 0.215, "#a03028 r0.3"), (0.42, 0.275, "#3f5468 r0.3"))]])


def panels(w, h):
    return prop([b(w, h, 0.03, 0, 0, 0, TILE_WALL), b(w + 0.04, 0.03, 0.04, 0, h, 0.002, ALUMINUM), b(w + 0.04, 0.03, 0.04, 0, -0.03, 0.002, ALUMINUM)])


def clipboard():
    return prop([b(0.24, 0.006, 0.33, 0, 0, 0, "walnut", r=0.002), b(0.1, 0.012, 0.03, 0, 0.006, -0.15, "chrome", r=0.004)])


def clock():
    return prop([cyl(0.33, 0.04, 0, -0.02, 0.02, DARK, turn=[90, 0, 0]), lathe([[0.15, 0], [0.165, 0], [0.165, 0.012], [0.15, 0.012], [0.15, 0]], 0, 0, 0.04, "chrome", 28, turn=[90, 0, 0])], script=S + "clock")


def bare(script, **k):
    return prop(k.pop("boxes", []), script=S + script, **k)


PROPS = {
    "lab_talks_table": interview_table(), "lab_talks_polygraph": polygraph(), "lab_talks_deck": deck(), "lab_talks_pendant": bare("pendant"), "lab_talks_glass": bare("glass"),
    "lab_talks_low_chair": low_chair(), "lab_talks_stool": stool(), "lab_talks_tall_chair": tall_chair(), "lab_talks_bench": bench(), "lab_talks_label": bare("label"),
    "lab_talks_panel_long": panels(4.4, 1.2), "lab_talks_panel_short": panels(2.6, 1.2), "lab_talks_clock": clock(),
    "lab_talks_booth": booth(), "lab_talks_recorder": recorder(), "lab_talks_typist": typist(), "lab_talks_swivel": swivel(), "lab_talks_tapes": tape_rack(), "lab_talks_cabinets": cabinets(), "lab_talks_sealed": bare("sealed"), "lab_talks_clipboard": clipboard(),
    "lab_talks_counter": counter(), "lab_talks_shelf": shelf(), "lab_talks_kitchen": bare("kitchen"), "lab_talks_pies": bare("pies", boxes=[hit(0.36, 0.55, 0.3, 0, 0, -0.03)]),
    "lab_talks_fridge": bare("fridge", boxes=[hit(0.74, 1.6, 0.05, 0, 0, -0.3), hit(0.05, 1.6, 0.6, -0.345, 0, -0.03), hit(0.05, 1.6, 0.6, 0.345, 0, -0.03), hit(0.74, 0.54, 0.6, 0, 0, -0.03), hit(0.74, 0.09, 0.6, 0, 1.53, -0.03)]),
    "lab_talks_vending": snackery(), "lab_talks_radio": bare("radio"), "lab_talks_samples": bare("samples"), "lab_talks_cart": cart(), "lab_talks_chess": bare("chess"), "lab_talks_cards": card_table(),
    "lab_talks_eating_table": eating_table(), "lab_talks_chair": prop(side_chair(), seats=[{"at": [0, 0.47, 0.02], "size": [0.5, 0.9, 0.5]}]), "lab_talks_cork": cork(),
}


def place():
    props = []

    def put(id, kind, x, z, yaw=0, y=None, **st):
        props.append(P("talks_" + id, kind if not kind.startswith("+") else "lab_talks_" + kind[1:], x, z, yaw, y, **st))

    def label(id, x, y, z, yaw, words_on, tall, **st):
        put(id, "+label", x, z, yaw, y, words_on=words_on, tall=tall, **st)

    def paper(id, x, y, z, yaw, text, lying=True, **st):
        put(id, "document", x, z, yaw, y, text="lab_talks/" + text, **({} if lying else {"standing": True, "fixed": True}), **st)

    # The interview room: x -1.5 to 4.5, z 10.3 to 15
    tx, tz, top = 0.8, 12.35, 0.745
    put("table", "+table", tx, tz)
    put("polygraph", "+polygraph", tx + 0.7, tz - 0.06, y=top)
    put("deck", "+deck", tx - 0.69, tz - 0.08, y=top)
    put("pendant", "+pendant", tx, tz, y=1.95)
    put("glass", "+glass", 0.8, 10.3)
    paper("colonel_card", tx + 0.02, top + 0.001, tz - 0.4, 180, "colonel_card")
    label("chair_a", 0.8, 1.55, 14.845, 180, "chair_a", 0.2, frame=ALUMINUM)
    put("chair_b", "+low_chair", -0.97, 13.9, 90, letter="B", card=[0, 0.52, -0.3], tilt=18)
    put("chair_c", "+stool", -1.05, 12.95, 90, letter="C", card=[-0.36, 0.95, 0], tilt=0)
    put("chair_d", "+tall_chair", -1.12, 12.1, 90, letter="D", card=[0, 1.46, -0.178], tilt=0)
    put("chair_e", "+bench", 3.45, 14.55, 180, letter="E", card=[0, 0.95, -0.325], tilt=0)
    label("window", 2.75, 1.62, 10.405, 0, "window", 0.17)
    put("panel_south", "+panel_long", 1.5, 14.835, 180, 1.32)
    put("panel_east", "+panel_long", 4.385, 12.7, -90, 1.32)
    put("panel_west", "+panel_long", -1.385, 12.7, 90, 1.32)
    put("clock", "+clock", 4.37, 12.4, -90, 1.95)
    paper("questions", 4.362, 1.55, 13.35, -90, "questions", lying=False)

    # The observers: x -1.5 to 4.5, z 7.3 to 10.3
    put("booth", "+booth", 0.8, 9.96, 180)
    put("recorder", "+recorder", 1.72, 9.98, 180, top)
    put("typist", "+typist", -0.33, 9.98, 180, top)
    put("sealed", "+sealed", 0.37, 9.8, 172, top)
    put("tapes", "+tapes", 1.62, 7.5, 0, 0.935)
    put("cabinets", "+cabinets", 1.62, 7.6)
    put("seat_a", "+swivel", 0.35, 9.3, -8)
    put("seat_b", "+swivel", 1.6, 9.28, 10)
    label("pool", 1.62, 1.72, 7.405, 0, "pool", 0.72, frame="walnut")
    label("low", 2.62, 1.55, 10.195, 180, "low", 0.16)
    put("log_board", "+clipboard", 0.72, 7.6, 8, 0.935)
    # The clipboard hangs over the end of the cabinets otherwise.
    paper("log", 0.92, 0.943, 7.6, 6, "log")
    props[-2]["at"] = [0.92, 7.6]
    paper("observers", 0.42, 1.55, 7.403, 0, "observers", lying=False)

    # The canteen: x 4.5 to 9, z 1.3 to 7.3. The counter runs down its west wall.
    cz, cx = 3.35, 4.935
    put("counter", "+counter", cx, cz, 90)
    for id, z, x in (("sink", 1.84, 4.91), ("soup", 2.42, 4.9), ("griddle", 3.0, 4.9), ("toaster", 3.55, 4.88), ("urn", 4.06, 4.86), ("trays", 5.04, 4.88)):
        put(id, "+kitchen", x, z, 90, 0.9, machine=id)
    put("pies", "+pies", 4.86, 4.6, 90, 0.9)
    put("bell", "+kitchen", 5.14, 3.72, 90, 0.9, machine="bell")
    put("shelf", "+shelf", 4.735, 2.52, 90, 1.52)
    put("radio", "+radio", 4.75, 3.3, 90, 1.55)
    label("menu", 4.605, 2.42, 2.7, 90, "menu", 0.66, frame=ALUMINUM)
    put("fridge", "+fridge", 4.94, 5.7, 90)
    put("cart", "+cart", 5.78, 1.62)
    put("samples", "+samples", 5.78, 1.62, 0, 0.86)
    paper("guest", 6.05, 1.5, 1.403, 0, "guest", lying=False)
    put("vending", "+vending", 8.4, 1.7)
    put("eating", "+eating_table", 8.5, 4.0)
    for id, x, z, yaw in (("north", 8.5, 3.11, 0), ("south", 8.5, 4.89, 180), ("west", 7.86, 4.0, 90)):
        put("chair_" + id, "+chair", x, z, yaw)
    put("cork", "+cork", 8.888, 4.0, -90, 1.55)
    for id, dz, y in (("hours", -0.42, 1.715), ("glove", -0.13, 1.77), ("roster", 0.13, 1.67), ("chess", 0.42, 1.78)):
        paper("board_" + id, 8.873, y, 4.0 + dz, -90, id, lying=False)
    put("chess", "+chess", 8.02, 7.195, 180, 1.6)
    put("bin", "waste_bin", 8.7, 6.95)
    put("cards", "+cards", 5.06, 6.72, 90)
    put("chair_cards", "+chair", 5.64, 6.72, -90)
    paper("poker", 5.24, 0.7355, 6.42, 60, "poker")
    lights = [desk_glow("talks_booth_glow", 0.2, 9.7, 1.25, 0.35, 2.2, "#ff9a78"), desk_glow("talks_counter_glow", 5.0, 3.2, 1.45, 0.4, 2.4)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "interview", "at": [3.4, 1.67, 14.0], "yaw": 58, "pitch": -12},
    {"name": "seat", "at": [0.8, 1.21, 13.26], "yaw": 0, "pitch": -14},
    {"name": "table", "at": [0.8, 1.5, 13.15], "yaw": 0, "pitch": -48},
    {"name": "pens", "at": [1.5, 1.2, 12.75], "yaw": 0, "pitch": -48},
    {"name": "chairs", "at": [2.6, 1.6, 12.6], "yaw": 100, "pitch": -12},
    {"name": "booth", "at": [2.9, 1.67, 8.2], "yaw": 128, "pitch": -14},
    {"name": "through_glass", "at": [0.9, 1.5, 9.35], "yaw": 180, "pitch": -10},
    {"name": "pool", "at": [1.5, 1.6, 9.0], "yaw": 0, "pitch": -8},
    {"name": "transcript", "at": [-0.33, 1.2, 9.6], "yaw": 180, "pitch": -26},
    {"name": "canteen", "at": [8.6, 1.67, 6.9], "yaw": 40, "pitch": -12},
    {"name": "counter", "at": [6.4, 1.6, 3.2], "yaw": 90, "pitch": -14},
    {"name": "counter_north", "at": [5.9, 1.5, 2.7], "yaw": 60, "pitch": -26},
    {"name": "counter_south", "at": [5.75, 1.5, 4.2], "yaw": 95, "pitch": -26},
    {"name": "samples", "at": [5.78, 1.5, 2.25], "yaw": 0, "pitch": -40},
    {"name": "east", "at": [5.7, 1.6, 4.6], "yaw": 298, "pitch": -10},
    {"name": "chess", "at": [8.02, 1.55, 6.3], "yaw": 180, "pitch": -5},
    {"name": "cards", "at": [5.65, 1.45, 6.72], "yaw": 90, "pitch": -50},
]
