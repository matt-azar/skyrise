"""The signals room of the secret lab: the receiver, the computer, and Dr. Halasz's corner.

What is printed on the panels, and where, comes from tools/assets/lab_signals.py. The knobs are
put on them by the scripts in game/props/secret_lab/signals_*.gd. Change all three together.
"""
from lab_kit import *

SCRIPT = "secret_lab/signals_"
KNOBS = "#1c1a18 r0.35"
SEAM = "#6d6045 r0.7"
LEATHER, OAK, OAK_DARK = "#7a4526 r0.5", "#8a6238 r0.55", "#5a3c22 r0.5"


def profile(points, wide, x, mat, solid=False):
    """An outline of [z, y] points, pushed out along x."""
    low = min(p[1] for p in points)
    return prism([[-p[0], p[1] - low] for p in points], wide, x, low, 0, mat, turn=[0, 90, 0], solid=solid)


def console(wide, upright=0.44):
    """One length of the long console: knee room, a desk, a slope for knobs and a wall for tubes."""
    q = [b(wide, 0.09, 0.46, 0, 0, -0.18, DARK),
         s(wide - 0.004, 0.655, 0.52, 0, 0.085, -0.17, SAND, 0.012),
         s(wide - 0.002, 0.045, 0.87, 0, 0.735, 0, IVORY, 0.012),
         b(wide - 0.002, 0.03, 0.008, 0, 0.7425, 0.433, ALUMINUM)]
    q += [profile([(0.09, 0.775), (-0.205, 1.165), (-0.43, 1.165), (-0.43, 0.775)], wide - 0.05, 0, SAND), hit(wide - 0.05, 0.38, 0.3, 0, 0.78, -0.28)]
    for side in (-1, 1): # Cheeks
        q += [profile([(0.115, 0.775), (0.115, 0.79), (-0.195, 1.2), (-0.43, 1.2), (-0.43, 0.775)], 0.022, side * (wide / 2 - 0.012), ALUMINUM)]
        q += [b(0.05, 0.66, 0.035, side * (wide / 2 - 0.05), 0.08, 0.38, STEEL, 0.008), b(0.07, 0.02, 0.05, side * (wide / 2 - 0.05), 0.06, 0.38, DARK)]
        q += [b(0.05, 0.03, 0.5, side * (wide / 2 - 0.05), 0.7, 0.14, STEEL)]
    if upright:
        q += [s(wide - 0.004, upright, 0.21, 0, 1.163, -0.325, SAND, 0.018), b(wide - 0.004, 0.014, 0.23, 0, 1.163 + upright, -0.325, ALUMINUM, 0.004)]
    else:
        q += [s(wide - 0.03, 0.025, 0.22, 0, 1.155, -0.32, ALUMINUM, 0.006)]
    doors = max(1, round(wide / 0.55))
    step = (wide - 0.12) / doors
    for i in range(doors):
        x = -wide / 2 + 0.06 + step * (i + 0.5)
        q += [b(step - 0.02, 0.58, 0.01, x, 0.115, 0.09, IVORY, 0.004), cyl(0.026, 0.012, x + step / 2 - 0.05, 0.42, 0.1, STEEL, turn=[90, 0, 0])]
        q += [b(step * 0.6, 0.006, 0.004, x, 0.17 + j * 0.02, 0.0955, SEAM) for j in range(6)]
    return q


def bezel(x, y, w, h, z, mat=STEEL, t=0.012):
    """A raised frame on an upright face."""
    return [b(w + 2 * t, t, 0.012, x, y + h / 2, z, mat, 0.003), b(w + 2 * t, t, 0.012, x, y - h / 2 - t, z, mat, 0.003),
            b(t, h, 0.012, x - w / 2 - t / 2, y - h / 2, z, mat, 0.003), b(t, h, 0.012, x + w / 2 + t / 2, y - h / 2, z, mat, 0.003)]


PROPS = {"lab_signals_net": prop([], script=SCRIPT + "net")}
PROPS["lab_signals_antenna"] = prop(console(1.5, 0) + [
    b(0.29, 0.22, 0.12, x, 1.18, -0.285, SAND, 0.014) for x in (-0.52, 0.52)] + [
    q for x in (-0.52, 0.52) for q in bezel(x, 1.29, 0.24, 0.17, -0.219)] + [
    lathe([[0.085, 0], [0.085, 0.012], [0.05, 0.022], [0.028, 0.05], [0.024, 0.13], [0, 0.13]], 0, 1.18, -0.3, STEEL)], script=SCRIPT + "antenna")
PROPS["lab_signals_receiver"] = prop(console(1.6) + bezel(-0.42, 1.39, 0.58, 0.28, -0.214, "#4a4c4d r0.4 m0.6") + bezel(0.17, 1.39, 0.38, 0.28, -0.214, "#4a4c4d r0.4 m0.6")
    + bezel(0.565, 1.46, 0.24, 0.17, -0.214), script=SCRIPT + "receiver")
PROPS["lab_signals_recorder"] = prop(console(0.8), script=SCRIPT + "recorder")
PROPS["lab_signals_answer"] = prop(console(1.2), script=SCRIPT + "answer")
PROPS["lab_signals_desk"] = prop(console(2.2, 0.525) + bezel(-0.5, 1.415, 0.92, 0.34, -0.214, "#4a4c4d r0.4 m0.6") + bezel(0.52, 1.425, 0.45, 0.45, -0.214, "#4a4c4d r0.4 m0.6", 0.018) + [
    # The tube is longer than the console is deep
    b(0.5, 0.46, 0.16, 0.52, 1.2, -0.5, SAND, 0.02), b(0.34, 0.32, 0.08, 0.52, 1.27, -0.61, SAND, 0.02)] + [b(0.28, 0.006, 0.004, 0.52, 1.32 + i * 0.03, -0.651, SEAM) for i in range(8)] + [
    b(1.0, 0.95, 0.012, x, 0.2, -0.437, IVORY, 0.004) for x in (-0.53, 0.53)] + [
    b(0.7, 0.007, 0.004, x, 0.3 + i * 0.022, -0.445, SEAM) for x in (-0.53, 0.53) for i in range(8)] + [
    cyl(0.026, 0.012, x, 1.07, -0.45, STEEL, turn=[90, 0, 0]) for x in (-0.98, -0.08, 0.08, 0.98)], script=SCRIPT + "desk")

# The chart and the board: a frame round a flat picture, hung by its middle
def frame(w, h, mat, t=0.035, lamps=False):
    q = [s(w + 0.02, h + 0.02, 0.03, 0, -h / 2 - 0.01, 0.017, DARK)]
    q += [b(w + 2 * t, t, 0.05, 0, h / 2, 0.026, mat, 0.006), b(w + 2 * t, t, 0.05, 0, -h / 2 - t, 0.026, mat, 0.006)]
    q += [b(t, h, 0.05, side * (w + t) / 2, -h / 2, 0.026, mat, 0.006) for side in (-1, 1)]
    if lamps:
        q += [b(w * 0.8, 0.03, 0.05, 0, h / 2 + t + 0.02, 0.1, ALUMINUM, 0.01), b(w * 0.78, 0.004, 0.03, 0, h / 2 + t + 0.016, 0.1, "#f4f0dc g1.2")]
        q += [tube([[x, h / 2 + 0.01, 0.03], [x, h / 2 + 0.06, 0.06], [x, h / 2 + 0.055, 0.1]], 0.006, ALUMINUM) for x in (-w * 0.3, w * 0.3)]
    return q
PROPS["lab_signals_chart"] = prop(frame(2.9, 1.45, ALUMINUM, lamps=True), script=SCRIPT + "chart")
PROPS["lab_signals_board"] = prop(frame(1.7, 0.99, OAK) + [b(1.7, 0.015, 0.07, 0, -0.545, 0.05, OAK, 0.004), b(0.12, 0.03, 0.05, 0.4, -0.53, 0.06, "#3a3a36 r0.9", 0.006),
    b(0.12, 0.012, 0.05, 0.4, -0.5, 0.06, OAK_DARK, 0.004), cyl(0.011, 0.07, -0.2, -0.53, 0.06, "#e8e6da r0.9", turn=[0, 0, 90]), cyl(0.011, 0.05, -0.31, -0.53, 0.065, "#e2a5c4 r0.9", turn=[0, 0, 90])], script=SCRIPT + "chart")
PROPS["lab_signals_clock"] = prop([lathe([[0.19, 0], [0.19, 0.03], [0.172, 0.036], [0.172, 0.028], [0, 0.028]], 0, -0.018, 0.018, STEEL, 36, turn=[90, 0, 0])], script=SCRIPT + "clock")

# The computer
def cabinet(w, h=1.86, d=0.7):
    q = [b(w - 0.02, 0.09, d - 0.06, 0, 0, 0, DARK), s(w - 0.01, h - 0.08, d, 0, 0.08, 0, SAND, 0.014), b(w - 0.01, 0.02, d + 0.01, 0, h, 0, ALUMINUM, 0.004)]
    return q
drive = [b(0.75, 0.09, 0.64, 0, 0, 0, DARK), s(0.76, 1.78, 0.57, 0, 0.08, -0.065, SAND, 0.014), b(0.76, 0.02, 0.71, 0, 1.86, 0, ALUMINUM, 0.004), hit(0.76, 1.78, 0.68, 0, 0.08, 0)]
drive += [b(0.76, 0.71, 0.13, 0, 0.08, 0.285, SAND, 0.008), b(0.76, 0.155, 0.13, 0, 1.703, 0.285, SAND, 0.008)] + [b(0.032, 0.92, 0.13, x, 0.785, 0.285, SAND) for x in (-0.364, 0.364)]
drive += [b(0.7, 0.57, 0.006, 0, 1.135, 0.221, "#34373a r0.45"), b(0.7, 0.345, 0.006, 0, 0.79, 0.222, "#26251f r0.5"), b(0.7, 0.016, 0.12, 0, 1.125, 0.285, ALUMINUM)] # Hollow behind the glass
drive += bezel(0, 1.42, 0.7, 0.56, 0.352, ALUMINUM, 0.014) + bezel(0, 0.965, 0.7, 0.32, 0.352, ALUMINUM, 0.014)
drive += [cyl(d, 0.09, x, y, 0.27, ALUMINUM, turn=[90, 0, 0]) for x, y, d in ((-0.06, 1.18, 0.03), (0.06, 1.18, 0.03), (0, 1.2, 0.055), (-0.3, 1.17, 0.022), (0.3, 1.17, 0.022))]
drive += [b(0.012, 0.32, 0.12, x, 0.8, 0.285, ALUMINUM, 0.003) for x in (-0.265, -0.115, 0.115, 0.265)]
drive += [b(0.66, 0.6, 0.012, 0, 0.13, 0.35, IVORY, 0.004)] + [b(0.5, 0.008, 0.004, 0, 0.2 + i * 0.024, 0.357, SEAM) for i in range(10)] + [cyl(0.026, 0.012, 0.27, 0.62, 0.36, STEEL, turn=[90, 0, 0])]
PROPS["lab_signals_drive"] = prop(drive, script=SCRIPT + "drive")
bay = cabinet(0.91) + [b(0.84, 0.42, 0.006, 0, 1.35, 0.347, "#2b2c2b r0.5")] + bezel(0, 1.56, 0.8, 0.38, 0.352, "#4a4c4d r0.4 m0.6")
plain = [b(0.84, 1.2, 0.014, 0, 0.1, 0.349, SAND, 0.006)] + [b(0.6, 0.007, 0.004, 0, 0.22 + i * 0.022, 0.357, SEAM) for i in range(9)] + [
    b(0.6, 0.007, 0.004, 0, 1.0 + i * 0.022, 0.357, SEAM) for i in range(9)] + [b(0.022, 0.13, 0.03, 0.37, 0.76, 0.363, ALUMINUM, 0.008)]
PROPS["lab_signals_frame"] = prop(bay + plain, script=SCRIPT + "frame")
# The one that opens is a shell with shelves in it
hollow = [b(0.89, 0.09, 0.64, 0, 0, 0, DARK), s(0.9, 1.8, 0.02, 0, 0.08, -0.34, SAND), s(0.03, 1.8, 0.7, -0.435, 0.08, 0, SAND), s(0.03, 1.8, 0.7, 0.435, 0.08, 0, SAND), s(0.9, 0.55, 0.69, 0, 1.31, 0, SAND, 0.01),
          b(0.9, 0.02, 0.71, 0, 1.86, 0, ALUMINUM, 0.004), b(0.84, 0.42, 0.006, 0, 1.35, 0.347, "#2b2c2b r0.5"), hit(0.84, 1.2, 0.3, 0, 0.1, -0.1)] + bezel(0, 1.56, 0.8, 0.38, 0.352, "#4a4c4d r0.4 m0.6")
hollow += [b(0.84, 0.014, 0.5, 0, 0.18 + i * 0.2, 0.06, STEEL) for i in range(5)] + [b(0.8, 0.13, 0.03, 0, 0.2 + i * 0.2, -0.1, "#57584f r0.6") for i in range(5)] + [
    tube([[-0.38 + j * 0.06, 0.2, 0.03], [-0.36 + j * 0.06, 0.55 + 0.05 * (j % 3), 0.1], [-0.38 + j * 0.06, 1.0 + 0.05 * (j % 2), 0.02]], 0.004, ("#a83a2a r0.6", "#c9b04a r0.6", "#e6dfc9 r0.6")[j % 3]) for j in range(5)]
PROPS["lab_signals_frame_open"] = prop(hollow, script=SCRIPT + "frame")

# Conduits and a cable ladder overhead, from the computer to the receiver
def ladder(hang):
    q = [b(6.0, 0.06, 0.018, 0, 0, side * 0.23, STEEL) for side in (-1, 1)] + [b(0.03, 0.018, 0.45, -2.85 + i * 0.3, 0.008, 0, STEEL) for i in range(20)]
    q += [tube([[-2.98, 0, 0], [-1, 0.008 * (i % 3), 0.02 * (i % 2)], [1, 0.004 * (i % 2), -0.02 * (i % 3)], [2.98, 0, 0]], 0.014 + 0.004 * (i % 3), ("#26282a r0.7", "#6d6b5e r0.7", "#8a764c r0.7")[i % 3], 0, 0.043, -0.17 + i * 0.045, 6) for i in range(8)]
    return q + [b(0.016, hang, 0.016, x, 0, z, STEEL) for x in (-2.6, 0, 2.6) for z in (-0.25, 0.25)]
PROPS["lab_signals_duct"], PROPS["lab_signals_duct_high"] = prop(ladder(0.64)), prop(ladder(0.18))
drop = [tube([[x, 0, 0], [x, 0.4, 0.01], [x * 0.9, 0.75, 0.0], [x * 0.7, 1.0, 0]], 0.016, ("#26282a r0.7", "#5a5a52 r0.7")[i % 2]) for i, x in enumerate((-0.2, -0.12, -0.04, 0.04, 0.12, 0.2))] + [b(0.5, 0.03, 0.06, 0, y, 0, STEEL) for y in (0.05, 0.55)]
PROPS["lab_signals_drop"] = prop(drop)

# Cards
punch = [s(1.0, 0.035, 0.62, 0, 0.72, 0, IVORY, 0.01), b(1.0, 0.02, 0.006, 0, 0.727, 0.311, ALUMINUM), b(0.92, 0.42, 0.24, 0, 0.3, -0.16, SAND, 0.012), hit(0.94, 0.72, 0.4, 0, 0, -0.08)]
punch += [b(0.045, 0.72, 0.045, x, 0, z, STEEL, 0.008) for x in (-0.46, 0.46) for z in (-0.26, 0.26)]
punch += [s(0.86, 0.45, 0.24, 0, 0.755, -0.165, SAND, 0.02), b(0.88, 0.014, 0.26, 0, 1.2, -0.165, ALUMINUM, 0.004), b(0.03, 0.012, 0.012, 0, 0.85, -0.04, STEEL), b(0.34, 0.022, 0.09, 0, 0.945, -0.02, "#3a3c3d r0.4 m0.5", 0.006),
          b(0.14, 0.13, 0.1, -0.33, 0.88, -0.01, IVORY, 0.01), b(0.1, 0.1, 0.085, -0.33, 0.9, 0.005, "#d8caa2 r0.9"), b(0.14, 0.07, 0.1, 0.33, 0.88, -0.01, IVORY, 0.01), b(0.1, 0.03, 0.085, 0.33, 0.95, 0.0, "#d8caa2 r0.9"),
          profile([(0.4 - 0.02, 0.755), (0.38, 0.768), (0.235, 0.8), (0.215, 0.8), (0.215, 0.755)], 0.4, 0.0, "#57584f r0.5"), b(0.42, 0.012, 0.19, 0, 0.753, 0.299, DARK, 0.004),
          tube([[0.03 * math.sin(i * 0.55), 0.762 + 0.03 * (i / 11) ** 6, 0.22 - i * 0.0245] for i in range(12)], 0.005, RUBBER, sides=6)]
punch += [b(0.187, 0.03, 0.083, 0.34, 0.755, 0.17, "#d8caa2 r0.9", turn=[0, 7, 0]), b(0.187, 0.002, 0.083, 0.33, 0.786, 0.175, "#e8dcb8 r0.9", turn=[0, 16, 0]), b(0.187, 0.002, 0.083, 0.3, 0.756, 0.06, "#e8dcb8 r0.9", turn=[0, -24, 0]),
          lathe([[0.03, 0], [0.034, 0.08], [0.031, 0.08], [0.028, 0.006], [0, 0.006]], -0.36, 0.755, 0.12, "#5b6a5a r0.4", 16)]
punch += [cyl(0.007, 0.15, -0.36 + x, 0.76, 0.12 + z, c, turn=[a, 0, d]) for x, z, a, d, c in ((0.008, 0, 6, -7, "#c9a227 r0.5"), (-0.008, 0.006, -5, 9, "#a81f6b r0.5"), (0, -0.01, -9, 2, "#c9a227 r0.5"))]
punch += [b(0.09, 0.05, 0.004, -0.35, 1.09, -0.043, "#26282a r0.5")] + [cyl(0.02, 0.012, x, 1.09, -0.04, c, turn=[90, 0, 0]) for x, c in ((0.31, STEEL), (0.35, STEEL), (0.39, "#a81f6b r0.4"))]
PROPS["lab_signals_punch"] = prop(punch, script=SCRIPT + "punch")
tray = [s(0.3, 0.72, 0.44, 0, 0, 0, SAND, 0.012), b(0.32, 0.02, 0.46, 0, 0.72, 0, IVORY, 0.006)] + [b(0.26, 0.2, 0.012, 0, 0.06 + i * 0.22, 0.217, IVORY, 0.004) for i in range(3)] + [b(0.1, 0.014, 0.025, 0, 0.17 + i * 0.22, 0.23, ALUMINUM, 0.004) for i in range(3)]
PROPS["lab_signals_tray_stand"] = prop(tray)
PROPS["lab_signals_tray"] = prop([b(0.24, 0.012, 0.38, 0, 0, 0, STEEL), b(0.012, 0.09, 0.38, -0.114, 0, 0, STEEL), b(0.012, 0.09, 0.38, 0.114, 0, 0, STEEL), b(0.24, 0.07, 0.012, 0, 0, 0.19, STEEL), b(0.24, 0.2, 0.012, 0, 0, -0.19, STEEL)], script=SCRIPT + "tray")
reader = [b(0.72, 0.09, 0.5, 0, 0, 0, DARK), s(0.76, 0.86, 0.6, 0, 0.08, 0, SAND, 0.016), b(0.78, 0.016, 0.62, 0, 0.94, 0, ALUMINUM, 0.004), b(0.68, 0.66, 0.012, 0, 0.12, 0.297, IVORY, 0.004), cyl(0.026, 0.012, 0.28, 0.45, 0.306, STEEL, turn=[90, 0, 0])]
reader += [b(0.24, 0.05, 0.16, -0.2, 0.955, 0.06, "#3a3c3d r0.4 m0.5", 0.01), b(0.012, 0.16, 0.13, -0.32, 0.98, 0.06, ALUMINUM), b(0.22, 0.15, 0.012, -0.21, 0.98, -0.01, ALUMINUM), b(0.18, 0.05, 0.085, -0.2, 1.0, 0.05, "#d8caa2 r0.9"),
           b(0.24, 0.02, 0.16, 0.2, 0.955, 0.06, "#3a3c3d r0.4 m0.5", 0.006), b(0.012, 0.1, 0.13, 0.32, 0.96, 0.06, ALUMINUM), b(0.18, 0.02, 0.085, 0.2, 0.975, 0.05, "#d8caa2 r0.9"), b(0.2, 0.1, 0.2, 0, 0.955, -0.14, SAND, 0.02)]
reader += [cyl(0.03, 0.18, x, 0.965, 0.06, RUBBER, turn=[90, 0, 0]) for x in (-0.05, 0.05)]
PROPS["lab_signals_reader"] = prop(reader, script=SCRIPT + "reader")
printer = [b(1.1, 0.08, 0.6, 0, 0, 0, DARK), s(1.16, 1.0, 0.69, 0, 0.07, 0, SAND, 0.02), b(1.18, 0.014, 0.7, 0, 1.062, 0, ALUMINUM, 0.004), b(1.08, 0.78, 0.012, 0, 0.12, 0.342, IVORY, 0.004)]
printer += [b(0.5, 0.007, 0.004, x, 0.2 + i * 0.024, 0.349, SEAM) for x in (-0.27, 0.27) for i in range(12)] + [s(0.24, 0.12, 0.6, x, 1.075, 0, SAND, 0.03) for x in (-0.46, 0.46)] + [
    s(0.7, 0.14, 0.24, 0, 1.075, -0.18, SAND, 0.03), b(0.68, 0.03, 0.16, 0, 1.075, 0.24, "#3a3c3d r0.4 m0.5", 0.01), cyl(0.05, 0.66, 0, 0.79, 0.07, RUBBER, turn=[0, 0, 90])]
printer += [b(0.38, 0.02 , 0.3, 0.004 * (i % 2), 0.1 + i * 0.021, -0.5, "#ece6d2 r0.9") for i in range(9)] + [b(0.5, 0.03, 0.36, 0, 0.07, -0.5, STEEL), b(0.38, 0.9, 0.004, 0, 0.28, -0.37, "#ece6d2 r0.9")]
PROPS["lab_signals_printer"] = prop(printer, script=SCRIPT + "printer")

tele = [b(0.1, 0.7, 0.1, 0, 0.03, -0.04, STEEL, 0.02), b(0.44, 0.04, 0.42, 0, 0, 0, STEEL, 0.015), hit(0.44, 0.9, 0.42, 0, 0, 0), b(0.5, 0.17, 0.46, 0, 0.7, 0, "#57584f r0.45", 0.03), b(0.48, 0.1, 0.02, 0, 0.87, 0.235, "#57584f r0.45", 0.008)]
tele += [profile([(0.24, 0.86), (0.24, 0.95), (0.08, 1.0), (-0.04, 1.05), (-0.23, 1.05), (-0.23, 0.86)], 0.46, 0, "#57584f r0.45"), cyl(0.04, 0.3, 0, 0.905, -0.03, RUBBER, turn=[0, 0, 90])]
tele += [b(0.04, 0.06, 0.1, x, 1.04, -0.03, "#57584f r0.45", 0.012) for x in (-0.17, 0.17)] + [cyl(0.036, 0.02, x, 1.055, -0.03, KNOBS, turn=[0, 0, 90]) for x in (-0.2, 0.2)] + [cyl(0.11, 0.24, 0, 0.98, -0.13, "#ece6d2 r0.9", turn=[0, 0, 90])]
PROPS["lab_signals_teleprinter"] = prop(tele, script=SCRIPT + "teleprinter")

# The tape library: pegs above, boxed reels on edge below
library = [s(1.12, 2.06, 0.06, 0, 0, -0.03, SAND), b(1.12, 0.09, 0.36, 0, 0, 0.0, DARK), s(1.12, 0.78, 0.38, 0, 0.09, 0.0, SAND, 0.01), b(1.14, 0.02, 0.4, 0, 0.87, 0.0, IVORY, 0.005), b(1.12, 0.1, 0.18, 0, 1.915, 0.09, SAND, 0.01)]
library += [b(0.03, 1.05, 0.18, x, 0.88, 0.09, SAND) for x in (-0.545, 0.545)] + [b(1.06, 0.018, 0.17, 0, 1.56 - i * 0.31, 0.09, STEEL) for i in range(3)] + [b(0.17, 0.028, 0.006, -0.39 + c * 0.26, 1.572 - r * 0.31 - 0.0, 0.173, PAPER) for r in range(3) for c in range(4)]
library += [b(0.5, 0.68, 0.012, x, 0.13, 0.188, "#4a4438 r0.8") for x in (-0.27, 0.27)]
for k, x0 in enumerate((-0.27, 0.27)):
    for row in range(2):
        for i in range(12):
            library.append(b(0.034, 0.29, 0.02, x0 - 0.215 + i * 0.039, 0.145 + row * 0.335, 0.196, (IVORY, STONE, "#a8936a r0.7", "#7d7a6c r0.7")[(i * 7 + row * 3 + k) % 4], 0.004))
            library.append(b(0.022, 0.09, 0.002, x0 - 0.215 + i * 0.039, 0.27 + row * 0.335, 0.2065, PAPER))
for i in range(12):
    x, y = -0.39 + (i % 4) * 0.26, 1.73 - (i // 4) * 0.31
    library += [cyl(0.232, 0.002, x, y, 0.001, "#a8936a r0.7", turn=[90, 0, 0]), cyl(0.08, 0.004, x, y, 0.001, "#c9b98f r0.7", turn=[90, 0, 0]), cyl(0.024, 0.075, x, y, 0.036, ALUMINUM, turn=[90, 0, 0])]
PROPS["lab_signals_library"] = prop(library, script=SCRIPT + "library")

PROPS["lab_signals_table"] = prop([s(0.9, 0.03, 0.42, 0, 0.72, 0, IVORY, 0.008), b(0.9, 0.018, 0.006, 0, 0.726, 0.211, ALUMINUM), b(0.84, 0.05, 0.36, 0, 0.67, 0, STEEL), b(0.8, 0.02, 0.34, 0, 0.2, 0, SAND)] + [
    b(0.035, 0.72, 0.035, x, 0, z, STEEL, 0.006) for x in (-0.42, 0.42) for z in (-0.18, 0.18)] + [
    b(0.05 + 0.012 * (i % 3), 0.27, 0.2, -0.33 + i * 0.075, 0.22, 0, ("#5b6a5a r0.8", "#7a4526 r0.8", "#3f4b58 r0.8", "#8a7a55 r0.8")[i % 4], 0.004) for i in range(8)] + [
    b(0.03, 0.05, 0.002, -0.33 + i * 0.075, 0.38, 0.101, PAPER) for i in range(8)])
PROPS["lab_signals_dictation"] = prop([b(0.24, 0.1, 0.24, 0, 0.005, 0, SAND, 0.02), b(0.2, 0.012, 0.16, 0, 0.1, 0, STEEL, 0.004), b(0.02, 0.05, 0.05, -0.1, 0.1, 0, STEEL, 0.004), b(0.02, 0.05, 0.05, 0.1, 0.1, 0, STEEL, 0.004),
    tube([[0.12, 0.05, -0.05], [0.2, 0.01, 0], [0.22, 0.012, 0.1]], 0.004, RUBBER), lathe([[0.02, 0], [0.026, 0.01], [0.02, 0.06], [0.03, 0.085], [0, 0.085]], 0.22, 0.02, 0.13, BAKELITE, 14, turn=[90, 0, 0])], script=SCRIPT + "dictation")

# Dr. Halasz's corner
globe = [cyl(0.42, 0.03, 0, 0, 0, OAK_DARK), lathe([[0.07, 0], [0.05, 0.03], [0.025, 0.06], [0.03, 0.2], [0.045, 0.28], [0.03, 0.38], [0.04, 0.5], [0, 0.5]], 0, 0.03, 0, OAK_DARK), hit(0.5, 1.15, 0.5, 0, 0, 0)]
globe += [tube([[0.3 * math.sin(math.radians(a)), 0.92 - 0.3 * math.cos(math.radians(a)), 0] for a in range(-90, 91, 15)], 0.009, OAK_DARK), cyl(0.03, 0.08, 0, 0.53, 0, OAK_DARK)]
globe += [b(0.045, 0.02, 0.012, 0.318 * math.cos(math.radians(a)), 0.91, 0.318 * math.sin(math.radians(a)), OAK, turn=[0, -a - 90, 0]) for a in range(0, 360, 15)]
PROPS["lab_signals_globe"] = prop(globe, script=SCRIPT + "globe")
arm = [b(0.72, 0.16, 0.7, 0, 0.16, 0, LEATHER, 0.05), hit(0.84, 0.42, 0.78, 0, 0, 0), hit(0.84, 1.0, 0.16, 0, 0, -0.36), b(0.56, 0.13, 0.58, 0, 0.31, 0.05, "#85502d r0.5", 0.055), b(0.62, 0.68, 0.17, 0, 0.36, -0.31, LEATHER, 0.075, [-11, 0, 0]), b(0.5, 0.5, 0.07, 0, 0.45, -0.225, "#85502d r0.5", 0.034, [-11, 0, 0])]
arm += [b(0.13, 0.32, 0.72, x, 0.24, 0, LEATHER, 0.06) for x in (-0.36, 0.36)] + [b(0.12, 0.035, 0.6, x, 0.55, 0.03, "#85502d r0.5", 0.017) for x in (-0.36, 0.36)] + [cyl(0.05, 0.13, x, 0, z, OAK_DARK) for x in (-0.32, 0.32) for z in (-0.3, 0.3)]
arm += [sph(0.018, 0.018, 0.012, x, y, -0.186 - (y - 0.55) * 0.19, OAK_DARK, 8) for x in (-0.12, 0.12) for y in (0.6, 0.76)]
arm += [b(0.5, 0.22, 0.02, 0.05, 0.86, -0.27, "#5d6d5c r0.95", 0.009, [-11, 0, 3]), b(0.5, 0.03, 0.2, 0.05, 1.03, -0.38, "#5d6d5c r0.95", 0.014, [0, 0, 3]), b(0.5, 0.4, 0.02, 0.05, 0.62, -0.47, "#5d6d5c r0.95", 0.009, [-8, 0, 3])] # A cardigan over its back
arm += [b(0.09, 0.05, 0.25, -0.12, 0, 0.62, "#8a3a2a r0.95", 0.024, [0, 9, 0]), b(0.09, 0.05, 0.25, 0.03, 0, 0.64, "#8a3a2a r0.95", 0.024, [0, -4, 0])] # Slippers
PROPS["lab_signals_armchair"] = prop(arm, seats=[{"at": [0, 0.44, 0.04], "yaw": 0, "size": [0.75, 1.0, 0.75]}])
side = [cyl(0.5, 0.025, 0, 0.54, 0, OAK), cyl(0.44, 0.02, 0, 0.2, 0, OAK), hit(0.42, 0.56, 0.42, 0, 0, 0)] + [cyl(0.03, 0.54, 0.17 * math.cos(a), 0, 0.17 * math.sin(a), OAK_DARK) for a in (0.5, 2.6, 4.7)]
side += [lathe([[0.075, 0], [0.075, 0.012], [0.03, 0.025], [0.014, 0.06], [0.012, 0.34], [0, 0.34]], -0.13, 0.565, -0.1, "brass"), b(0.17, 0.035, 0.24, 0.02, 0.22, 0.02, "#5b6a5a r0.8", 0.006), b(0.16, 0.03, 0.22, 0.03, 0.255, 0.0, "#7a4526 r0.8", 0.006, [0, 14, 0])]
PROPS["lab_signals_side"] = prop(side, script=SCRIPT + "lamp")
low = [s(1.0, 0.56, 0.4, 0, 0.12, 0, OAK, 0.012), b(1.04, 0.022, 0.44, 0, 0.68, 0, OAK, 0.006)] + [b(0.48, 0.5, 0.012, x, 0.15, 0.2, OAK_DARK, 0.005) for x in (-0.247, 0.247)] + [cyl(0.02, 0.018, x, 0.41, 0.215, "brass", turn=[90, 0, 0]) for x in (-0.04, 0.04)] + [cyl(0.035, 0.12, x, 0, z, OAK_DARK) for x in (-0.45, 0.45) for z in (-0.15, 0.15)]
PROPS["lab_signals_low"] = prop(low)
radio = [b(0.5, 0.29, 0.21, 0, 0.012, 0, "#6b3d20 r0.3", 0.05), b(0.48, 0.02, 0.19, 0, 0, 0, OAK_DARK, 0.006), b(0.25, 0.22, 0.008, -0.12, 0.045, 0.104, "#c9b98a r0.95", 0.003)] + [b(0.005, 0.22, 0.008, -0.225 + i * 0.03, 0.045, 0.109, "#5a2f1c r0.3") for i in range(8)]
PROPS["lab_signals_radio"] = prop(radio + bezel(0.115, 0.185, 0.24, 0.1, 0.106, "brass", 0.006), script=SCRIPT + "radio")
PROPS["lab_signals_rug"] = prop([b(2.1, 0.01, 1.7, 0, 0, 0, "rug_tan"), b(2.1, 0.011, 0.05, 0, 0, 0.82, "#6b4a30 r0.95"), b(2.1, 0.011, 0.05, 0, 0, -0.82, "#6b4a30 r0.95")])
chair = [lathe([[0.03, 0], [0.03, 0.2], [0.045, 0.21], [0, 0.21]], 0, 0.1, 0, STEEL, 16), cyl(0.05, 0.12, 0, 0.29, 0, DARK), hit(0.42, 0.45, 0.42, 0, 0, 0), b(0.46, 0.07, 0.44, 0, 0.41, 0, "#9c8a62 r0.6", 0.032), b(0.4, 0.27, 0.055, 0, 0.66, -0.22, "#9c8a62 r0.6", 0.026, [-8, 0, 0]),
         tube([[0, 0.38, -0.05], [0, 0.4, -0.24], [0, 0.55, -0.275], [0, 0.78, -0.26]], 0.014, STEEL)]
for i in range(5):
    a = math.radians(i * 72 + 20)
    chair += [tube([[0, 0.12, 0], [0.13 * math.cos(a), 0.1, 0.13 * math.sin(a)], [0.27 * math.cos(a), 0.065, 0.27 * math.sin(a)]], 0.015, STEEL), sph(0.05, 0.05, 0.05, 0.27 * math.cos(a), 0, 0.27 * math.sin(a), RUBBER, 10)]
PROPS["lab_signals_chair"] = prop(chair, seats=[{"at": [0, 0.48, 0.0], "yaw": 0, "size": [0.5, 0.95, 0.5]}])
def can(x, y, z, d=0.29, h=0.034, mat="#a9abaa r0.35 m0.7"): return [cyl(d, h, x, y, z, mat), cyl(d + 0.006, 0.012, x, y + h - 0.01, z, mat)]
# A table to work at, with a light box that shows two plates of the same stars in turn
work = [s(1.6, 0.035, 0.86, 0, 0.75, 0, OAK, 0.01), b(1.52, 0.09, 0.78, 0, 0.665, 0, SAND), b(1.44, 0.02, 0.7, 0, 0.18, 0, SAND)] + [b(0.05, 0.75, 0.05, x, 0, z, STEEL, 0.008) for x in (-0.74, 0.74) for z in (-0.37, 0.37)]
work += [b(0.4, 0.01, 0.008, x, 0.71, 0.392, SEAM) for x in (-0.4, 0.4)] + [b(0.12, 0.016, 0.022, x, 0.695, 0.4, ALUMINUM, 0.005) for x in (-0.4, 0.4)]
work += [profile([(0.3, 0.785), (0.3, 0.83), (-0.22, 1.0), (-0.26, 1.0), (-0.26, 0.785)], 0.66, -0.36, "#57584f r0.5"), b(0.3, 0.03, 0.02, -0.36, 0.795, 0.305, STEEL, 0.004)]
work += [cyl(0.05, 0.88, 0.32, 0.37, -0.3, "#ece6d2 r0.9", turn=[0, 0, 90]), cyl(0.045, 0.7, 0.36, 0.458, -0.235, "#dcd4ba r0.9", turn=[0, 0, 90]), cyl(0.05, 0.75, 0.33, 0.478, -0.27, "#e6dfc6 r0.9", turn=[0, 0, 90])]
work += [b(0.38, 0.005, 0.3, 0.42, 0.786, 0.1, "#e9e5d3 r0.95", turn=[0, 7, 0]), b(0.3, 0.005, 0.22, 0.52, 0.792, 0.16, "#f0ead8 r0.95", turn=[0, -12, 0]), b(0.42, 0.003, 0.035, 0.4, 0.799, 0.24, "#c9a227 r0.5", turn=[0, 4, 0]), cyl(0.007, 0.16, 0.6, 0.724, 0.06, "#a81f6b r0.5", turn=[90, 40, 0])]
work += [lathe([[0.038, 0], [0.042, 0.004], [0.042, 0.014], [0.036, 0.014], [0.034, 0.004]], 0.25, 0.788, 0.33, STEEL, 20), b(0.09, 0.01, 0.014, 0.33, 0.79, 0.33, OAK_DARK, 0.004)] # A reading glass
work += [q for i in range(4) for q in can(-0.5, 0.2 + i * 0.036, 0.05)] + [q for i in range(6) for q in can(-0.12, 0.2 + i * 0.036, -0.03)] + [b(0.4, 0.22, 0.3, 0.42, 0.2, 0, "#a08a5e r0.9", 0.006), b(0.41, 0.03, 0.31, 0.42, 0.42, 0, "#8d7850 r0.9", 0.006), b(0.12, 0.07, 0.002, 0.42, 0.29, 0.151, PAPER)]
PROPS["lab_signals_work"] = prop(work, script=SCRIPT + "plates")
cart = [b(0.66, 0.025, 0.4, 0, y, 0, STEEL, 0.006) for y in (0.16, 0.5, 0.84)] + [b(0.66, 0.03, 0.008, 0, y + 0.02, z, STEEL) for y in (0.16, 0.5, 0.84) for z in (-0.2, 0.2)]
cart += [b(0.022, 0.94, 0.022, x, 0.08, z, ALUMINUM) for x in (-0.33, 0.33) for z in (-0.19, 0.19)] + [tube([[x, 0.98, -0.19], [x * 1.12, 1.0, -0.1], [x * 1.12, 1.0, 0.1], [x, 0.98, 0.19]], 0.011, ALUMINUM) for x in (-0.33, 0.33)] + [cyl(0.075, 0.025, x, 0.035, z, RUBBER, turn=[0, 0, 90]) for x in (-0.33, 0.33) for z in (-0.19, 0.19)]
cart += [q for i in range(3) for q in can(-0.15, 0.865 + i * 0.036, 0.02)] + can(0.17, 0.865, -0.02) + [q for i in range(7) for q in can(-0.15, 0.525 + i * 0.036, 0)] + [q for i in range(5) for q in can(0.16, 0.525 + i * 0.036, 0.02)] + [
    b(0.28, 0.24, 0.3, -0.15, 0.185, 0, "#a08a5e r0.9", 0.006), b(0.24, 0.17, 0.28, 0.17, 0.185, 0, "#8d7850 r0.9", 0.006)] + [hit(0.72, 1.0, 0.44, 0, 0, 0)]
PROPS["lab_signals_cart"] = prop(cart)
PROPS["lab_signals_poster"] = prop([b(1.32, 0.02, 0.02, 0, y, 0.03, OAK_DARK, 0.006) for y in (0.47, -0.49)], script=SCRIPT + "chart")
PROPS["lab_signals_photo"] = prop(frame(0.78, 0.643, OAK_DARK, 0.028), script=SCRIPT + "chart")
PROPS["lab_signals_strip"] = prop([b(0.045, 0.1, 0.002, x, y, 0.0375, "#d9c98a r0.6", turn=[0, 0, a]) for x, y, a in ((-1.46, 0.07, 40), (1.46, 0.07, -38), (-1.46, -0.17, -40), (1.46, -0.17, 42), (0.0, 0.1, 3))], script=SCRIPT + "chart")
PROPS["lab_signals_pin"] = prop([cyl(0.012, 0.012, 0, 0, 0.006, "#a81f6b r0.4", turn=[90, 0, 0])])


def thrift(boxes):
    """Leaves out roundness too small to see: this room has hundreds of little parts."""
    for q in boxes:
        shape = q.get("shape", "box")
        if shape == "box" and q.get("radius", 1) <= 0.012:
            del q["radius"]
        elif shape == "tube":
            q["sides"] = min(q.get("sides", 8), 6)
        elif shape == "cylinder" and q["size"][0] <= 0.31:
            r, h = q["size"][0] / 2, q["size"][1]
            q.update(shape="lathe", points=[[r, 0], [r, h], [0, h]], sides=8 if r < 0.012 else 14 if r < 0.06 else 20)
    return boxes


for one in PROPS.values():
    thrift(one.get("boxes", []))
for name in ("armchair", "globe", "work", "cart", "chair"):
    PROPS["lab_signals_" + name]["lods"] = True


def place():
    West, East = 90, -90 # The way things on these walls face is into the room
    paper = lambda name, text, x, z, yaw=0, y=0.782, **k: P("signals_" + name, "document", x, z, yaw, y, text="lab_signals/" + text, **k)
    pinned = lambda name, text, x, z, yaw, y: paper(name, text, x, z, yaw, y, standing=True)
    props = [
        P("signals_net", "lab_signals_net", -14.8, 5.3, y=1.0),
        # The receiver, along the west wall
        P("signals_antenna", "lab_signals_antenna", -19.41, 6.55, West), P("signals_receiver", "lab_signals_receiver", -19.41, 5.0, West),
        P("signals_recorder", "lab_signals_recorder", -19.41, 3.8, West), P("signals_answer", "lab_signals_answer", -19.41, 2.8, West),
        P("signals_chart", "lab_signals_chart", -19.848, 5.8, West, 2.42, words_for_it=""),
        P("signals_chair_receiver", "lab_signals_chair", -18.25, 5.05, -78), P("signals_chair_desk", "lab_signals_chair", -15.1, 6.3, -100), P("signals_chair_punch", "lab_signals_chair", -10.75, 5.3, 80),
        # The north wall
        P("signals_teleprinter", "lab_signals_teleprinter", -18.85, 1.68), P("signals_table", "lab_signals_table", -16.9, 1.64), P("signals_dictation", "lab_signals_dictation", -17.1, 1.64, 6, 0.75),
        P("signals_board", "lab_signals_board", -16.9, 1.402, 0, 1.95, picture="board", size=[1.7, 0.99], glow=0.12, words_for_it="board"),
        P("signals_clock", "lab_signals_clock", -14.5, 1.402, 0, 2.62),
        # The computer
        *[P(f"signals_drive_{i + 1}", "lab_signals_drive", -19.4 + i * 0.78, 8.83, 180, number=i + 1) for i in range(4)],
        P("signals_frame_a", "lab_signals_frame", -16.2, 8.83, 180, seed=1.0), P("signals_frame_b", "lab_signals_frame_open", -15.28, 8.83, 180, seed=2.0, opens=True), P("signals_frame_c", "lab_signals_frame", -14.36, 8.83, 180, seed=5.0),
        P("signals_desk", "lab_signals_desk", -16.3, 5.9, West),
        P("signals_duct_a", "lab_signals_duct", -16.7, 8.75, 0, 2.86), P("signals_duct_b", "lab_signals_duct_high", -19.55, 6.2, 90, 3.32),
        P("signals_drop_a", "lab_signals_drop", -17.8, 8.75, 0, 1.88), P("signals_drop_b", "lab_signals_drop", -14.6, 8.75, 0, 1.88),
        # Cards and paper, along the east wall
        P("signals_library", "lab_signals_library", -9.8, 4.25, East), P("signals_punch", "lab_signals_punch", -9.95, 5.4, East),
        P("signals_tray_stand", "lab_signals_tray_stand", -9.86, 6.2, East), P("signals_tray", "lab_signals_tray", -9.86, 6.2, East, 0.74),
        P("signals_reader", "lab_signals_reader", -9.95, 6.85, East), P("signals_printer", "lab_signals_printer", -10.28, 7.98, East),
        P("signals_work", "lab_signals_work", -12.75, 5.75, East), P("signals_cart", "lab_signals_cart", -13.3, 8.98, 180),
        P("signals_poster", "lab_signals_poster", -9.597, 5.95, East, 2.32, picture="poster", size=[1.3, 0.94], glow=0.12), P("signals_strip", "lab_signals_strip", -9.572, 6.9, East, 3.08, picture="strip", size=[3.0, 0.293], glow=0.12),
        P("signals_photo", "lab_signals_photo", -11.75, 1.402, 0, 1.78, picture="photo", size=[0.78, 0.643], glow=0.12),
        # Dr. Halasz's corner
        P("signals_rug", "lab_signals_rug", -11.35, 2.75, 0), P("signals_armchair", "lab_signals_armchair", -10.45, 2.3, -50), P("signals_side", "lab_signals_side", -10.0, 3.2, -60),
        P("signals_low", "lab_signals_low", -11.75, 1.64), P("signals_radio", "lab_signals_radio", -11.92, 1.62, -6, 0.702), P("signals_globe", "lab_signals_globe", -12.85, 1.85, 20),
        # Paper
        paper("how", "how", -18.99, 5.72, 84), paper("heard", "heard", -19.0, 3.72, 97), paper("polite", "polite", -19.02, 2.42, 95), paper("programs", "programs", -10.02, 7.12, -84, 0.965),
        paper("diary", "diary", -11.42, 1.68, 12, 0.703), paper("letter", "letter", -16.62, 1.66, -8, 0.752),
        pinned("fridge", "fridge", -13.35, 1.406, 0, 1.75), pinned("notice", "notice", -9.603, 5.0, East, 1.6), pinned("forecast", "forecast", -9.603, 6.75, East, 1.6),
    ]
    lights = [desk_glow("signals_desk_glow", -18.6, 5.4, 2.3, 0.5, 3.6), desk_glow("signals_corner_glow", -10.6, 2.8, 1.6, 0.7, 3.4), desk_glow("signals_cards_glow", -10.6, 6.6, 2.3, 0.35, 3.0, TUBE)]
    return {"props": props, "lights": lights}


def _view(name, x, z, yaw, pitch=-6, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
def _use(node, station="Station", name=None, **k): return {"name": "use_" + (name or node.lower()), "at": [-14, 1.67, 5], "yaw": 0, "pitch": 0, "station": f"Generated/Props/Signals{node}/{station}", "use": True, **k}
VIEWS = [
    _view("enter", -14.4, 1.9, 150, -8), _view("console", -15.6, 4.2, 80, -4), _view("computer", -13.4, 5.6, 128, -5), _view("cards", -13.4, 6.4, 268, -10), _view("corner", -13.2, 4.6, 318, -12),
    _view("north", -16.9, 4.6, 5, -10), _view("across", -10.6, 8.3, 58, -8), _view("close_console", -18.1, 3.4, 105, -16), _view("close_library", -11.2, 4.4, 272, -8), _view("close_drive", -18.9, 7.4, 190, -8),
    _view("work", -13.9, 6.9, 312, -24), _view("close_corner", -12.1, 3.9, 312, -14),
    _use("Antenna", call=["aim", "tower"]), _use("Receiver", call=["show_off", "tower"]), _use("Answer", call=["show_off"]), _use("Desk", "Picture", "tube", call=["show_off", "tower"]), _use("Desk", "Console", "switches"), _use("Punch"), _use("Teleprinter"), _use("Board"),
]
