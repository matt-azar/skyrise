"""The secret lab's physics rooms: the laboratory itself, the centrifuge and the test cell.

Scripts are game/props/secret_lab/physics_*.gd. What is printed comes from
tools/assets/lab_physics.py, sounds from tools/audio/lab_physics.py. The kinds arm, cab,
cab_door, bucket, ring_*, thing_*, wheel, counter and drawer_* are only used by scripts,
so run the whole scripts/generate after changing one.
"""
from lab_kit import *

SCRIPTS = "secret_lab/physics_"
BRASS, COPPER, CHROME = "#b08a45 r0.28 m0.95", "#b0713c r0.3 m0.95", "#d4d7d8 r0.12 m1"
SLATE, TOPS, CANVAS, WOOD, LEATHER = "#25332d r0.85", "#2b2d2c r0.35", "#b3a78b r0.95", "#96693c r0.55", "#5a3d2a r0.55"
CREAM = "#e9e4d2 r0.5"
T = math.tau
_box = b


def b(w, h, d, x, y, z, mat, r=None, **k):
    """Rounds an edge only where it shows: a rounded box is 25 times as many triangles."""
    return _box(w, h, d, x, y, z, mat, r if r and r >= 0.008 and min(w, h, d) >= 0.025 else None, **k)


def cyl(dia, h, x, y, z, mat, solid=False, turn=None):
    """With no more sides than its size needs."""
    if solid: return _box(dia, h, dia, x, y, z, mat, solid=True, turn=turn, shape="cylinder")
    return lathe([(0, 0), (dia / 2, 0), (dia / 2, h), (0, h)], x, y, z, mat, 6 if dia < 0.02 else 8 if dia < 0.05 else 14 if dia < 0.15 else 24 if dia < 0.6 else 40, turn=turn)


def ring(r, y, rad, mat, n=40, a0=0.0, a1=360.0, sides=8):
    """A round bar lying flat."""
    return tube([[r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y, r * math.sin(math.radians(a0 + (a1 - a0) * i / n))] for i in range(n + 1)], rad, mat, sides=sides)


def hoop(r, rad, mat, n=36, sides=8, y=0.0):
    """The same, standing up in x and y, around y."""
    return tube([[r * math.cos(T * i / n), y + r * math.sin(T * i / n), 0] for i in range(n + 1)], rad, mat, sides=sides)


def xcyl(dia, long, x, y, z, mat, **k): return cyl(dia, long, x, y - long / 2, z, mat, turn=[0, 0, 90], **k) # Lying along x, by its middle
def zcyl(dia, long, x, y, z, mat, **k): return cyl(dia, long, x, y - long / 2, z, mat, turn=[90, 0, 0], **k)
def fence(r, h, n=16): return [b(2 * r * math.sin(math.pi / n) + 0.02, h, 0.05, r * math.sin(T * i / n), 0, r * math.cos(T * i / n), "none", solid=True, turn=[0, 360 * i / n, 0]) for i in range(n)]
def screws(points, z, mat=STEEL, dia=0.012): return [zcyl(dia, 0.004, x, y, z, mat) for x, y in points]


# --- The centrifuge

def centrifuge():
    o = [cyl(5.7, 0.008, 0, 0.002, 0, "#4d4e49 r0.7"), ring(2.74, 0.012, 0.018, YELLOW, 60, sides=4),
         lathe([(0, 0), (0.82, 0), (0.82, 0.1), (0.7, 0.14), (0.52, 0.5), (0.44, 0.95), (0.5, 1.0), (0.5, 1.12), (0.3, 1.14), (0, 1.14)], 0, 0, 0, SAND, solid=True, sides=32),
         lathe([(0.5, 0), (0.53, 0.01), (0.53, 0.05), (0.5, 0.06)], 0, 1.03, 0, ALUMINUM, sides=32)]
    for i in range(12): # Bolts, and the motor's ribs
        a = T * i / 12
        o += [cyl(0.05, 0.035, 0.76 * math.cos(a), 0.1, 0.76 * math.sin(a), STEEL), b(0.03, 0.62, 0.05, 0.56 * math.cos(a), 0.28, 0.56 * math.sin(a), "#a5926f r0.45", turn=[0, -math.degrees(a), 0])]
    # The rail, open at the gate, and a chain of posts
    for y, rad in ((1.06, 0.022), (0.58, 0.014), (0.1, 0.014)): o.append(ring(2.9, y, rad, YELLOW if y > 1 else ALUMINUM, 48, 10.5, 349.5))
    for i in range(13):
        a = math.radians(10.5 + 339 * i / 12)
        o.append(cyl(0.045, 1.06, 2.9 * math.cos(a), 0, 2.9 * math.sin(a), ALUMINUM))
        o.append(cyl(0.11, 0.012, 2.9 * math.cos(a), 0, 2.9 * math.sin(a), STEEL))
    # The gate: two posts, a bar with stripes, and a step up to the cab
    for z in (-0.72, 0.72):
        o += [b(0.09, 1.28, 0.09, 2.95, 0, z, YELLOW, 0.012), b(0.13, 0.02, 0.13, 2.95, 0, z, STEEL)]
        o += [b(0.094, 0.07, 0.094, 2.95, 0.15 + 0.28 * i, z, MAGENTA) for i in range(4)]
    o += [b(0.05, 0.05, 1.36, 2.93, 0.42, 0, YELLOW, 0.012), b(0.03, 0.03, 1.36, 2.93, 0.16, 0, ALUMINUM)]
    o += [b(0.054, 0.054, 0.1, 2.93, 0.418, -0.5 + 0.25 * i, MAGENTA) for i in range(5)]
    o += [b(0.12, 0.15, 0.13, 2.99, 1.05, -0.72, CREAM, 0.012), cyl(0.075, 0.03, 3.06, 1.115, -0.72, "#c8402c r0.35", turn=[0, 0, 90]), cyl(0.05, 0.05, 2.95, 1.28, 0.72, STEEL)]
    o += [b(0.3, 0.17, 0.7, 2.56, 0, 0, STONE, 0.02), b(0.28, 0.01, 0.66, 2.56, 0.17, 0, RUBBER)]
    o += fence(2.92, 1.1, 20) + [cyl(0.05, 2.35, -0.2, 1.14, 0, DARK), lathe([(0, 0), (0.16, 0), (0.2, 0.05), (0.2, 0.12), (0, 0.12)], -0.2, 3.38, 0, DARK)] # The slip rings' cable goes up to the ceiling
    return prop(o, script=SCRIPTS + "centrifuge", lods=True)


def arm():
    """Turns about 0. The cab hangs at x 1.72 between the prongs."""
    y = 1.35
    o = [lathe([(0, 0), (0.42, 0), (0.42, 0.06), (0.34, 0.1), (0.34, 0.3), (0.26, 0.36), (0, 0.36)], 0, 1.17, 0, IVORY, sides=28), cyl(0.12, 0.66, 0, 1.5, 0, IVORY), sph(0.15, 0.15, 0.15, 0, 2.1, 0, ALUMINUM, 14)]
    for yy in (y + 0.1, y - 0.1): # A box truss
        for z in (-0.1, 0.1): o.append(b(2.65, 0.035, 0.035, -0.42, yy - 0.017, z, IVORY))
    for i in range(11):
        x = -1.66 + 0.245 * i
        for z in (-0.1, 0.1): o.append(b(0.022, 0.29, 0.018, x + 0.12, y - 0.145, z, IVORY, turn=[0, 0, 42 if i % 2 else -42]))
        o.append(b(0.02, 0.02, 0.2, x, y + 0.09, 0, IVORY))
    o += [b(0.1, 0.22, 1.7, 0.88, y - 0.11, 0, IVORY, 0.02)]
    for z in (-0.795, 0.795): # Prongs and trunnions
        o += [b(0.95, 0.15, 0.055, 1.32, y - 0.075, z, IVORY, 0.012), zcyl(0.2, 0.07, 1.72, y, z, ALUMINUM), zcyl(0.1, 0.16, 1.72, y, z * 0.93, STEEL)]
        o += [zcyl(0.02, 0.012, 1.72 + 0.075 * math.cos(T * i / 6), y + 0.075 * math.sin(T * i / 6), z * 1.05, DARK) for i in range(6)]
        o.append(tube([[0, 2.12, 0], [1.6, y + 0.07, z]], 0.011, STEEL, sides=6))
        o += [b(0.14, 0.152, 0.057, 1.05 + 0.3 * i, y - 0.076, z, MAGENTA if i % 2 else YELLOW) for i in range(2)]
    for z in (-0.09, 0.09): o.append(tube([[0, 2.12, 0], [-1.5, y + 0.12, z]], 0.011, STEEL, sides=6))
    for i in range(6): o.append(xcyl(0.58, 0.058, -1.4 - 0.066 * i, y, 0, DARK if i % 2 else STEEL))
    o += [xcyl(0.12, 0.5, -1.55, y, 0, ALUMINUM), b(0.05, 0.05, 0.42, -1.02, y - 0.03, 0.18, IVORY), b(0.34, 0.12, 0.02, -0.7, y - 0.06, 0.125, CREAM), b(0.34, 0.12, 0.02, 0.6, y - 0.06, 0.125, CREAM)]
    return prop(o, lods=True)


def cab():
    """Origin: the middle of its floor. It faces -Z, and +X is outward. The middle of the outer side is the door."""
    skin, lining = SAND, "#c9bfa4 r0.7"
    o = [b(1.0, 0.06, 1.38, 0, 0, 0, skin, 0.025), b(1.0, 0.06, 1.38, 0, 1.44, 0, skin, 0.025), b(0.9, 0.006, 1.28, 0, 0.06, 0, RUBBER), b(0.86, 0.004, 1.24, 0, 1.434, 0, lining)]
    for z in (-0.67, 0.67): o.append(b(0.98, 1.4, 0.04, 0, 0.05, z, skin, 0.012))
    # The inner side, with a window beside the head
    w0, w1, y0, y1 = -0.4, 0.3, 0.98, 1.27
    for x, inner in ((-0.48, True), (0.48, False)):
        if inner:
            o += [b(0.035, y0 - 0.05, 1.32, x, 0.05, 0, skin), b(0.035, 1.45 - y1, 1.32, x, y1, 0, skin), b(0.035, y1 - y0, 0.66 + w0, x, y0, (-0.66 + w0) / 2, skin), b(0.035, y1 - y0, 0.66 - w1, x, y0, (0.66 + w1) / 2, skin)]
            o += [b(0.05, 0.02, w1 - w0 + 0.04, x, y0 - 0.02, (w0 + w1) / 2, ALUMINUM), b(0.05, 0.02, w1 - w0 + 0.04, x, y1, (w0 + w1) / 2, ALUMINUM), b(0.006, y1 - y0, w1 - w0, x, y0, (w0 + w1) / 2, GLASS)]
        else:
            o += [b(0.035, 1.4, 0.24, x, 0.05, -0.545, skin), b(0.035, 1.4, 0.24, x, 0.05, 0.545, skin), b(0.035, 0.1, 0.86, x, 1.36, 0, skin), b(0.035, 0.05, 0.86, x, 0.05, 0, skin)]
    for z in (-0.67, 0.67): # Ribs outside, trunnion plates
        o += [b(1.02, 0.03, 0.05, 0, 0.3, z, "#a5926f r0.45"), b(1.02, 0.03, 0.05, 0, 1.2, z, "#a5926f r0.45"), zcyl(0.24, 0.03, 0, 0.95, z * 1.035, ALUMINUM)]
    for x in (-0.44, 0.44):
        for z in (-0.6, 0.6): o.append(b(0.05, 1.36, 0.05, x, 0.06, z, "#a5926f r0.45", 0.01))
    # Inside: panel, lamp bar, seat, straps, lever box
    o += [b(0.8, 0.5, 0.05, 0, 0.8, -0.63, "#33383a r0.5", 0.012, turn=[-6, 0, 0]), b(0.84, 0.03, 0.13, 0, 1.3, -0.6, "#33383a r0.5", 0.01), b(0.84, 0.32, 0.1, 0, 0.46, -0.62, "#33383a r0.5", 0.012)]
    o += screws([(-0.37, 1.24), (0.37, 1.24), (-0.37, 0.84), (0.37, 0.84)], -0.598)
    o += [b(0.02, 0.5, 0.05, -0.43, 0.76, -0.4, "#33383a r0.5"), b(0.46, 0.1, 0.44, 0, 0.36, 0.26, LEATHER, 0.035), b(0.4, 0.3, 0.36, 0, 0.06, 0.28, "#33383a r0.5", 0.01), b(0.44, 0.68, 0.1, 0, 0.44, 0.52, LEATHER, 0.035, turn=[-8, 0, 0]),
          b(0.24, 0.15, 0.07, 0, 1.12, 0.56, LEATHER, 0.03), b(0.05, 0.5, 0.012, -0.12, 0.56, 0.455, CANVAS, turn=[-8, 0, 0]), b(0.05, 0.5, 0.012, 0.12, 0.56, 0.455, CANVAS, turn=[-8, 0, 0]),
          b(0.1, 0.04, 0.03, 0, 0.47, 0.42, ALUMINUM, 0.006), b(0.09, 0.44, 0.24, 0.3, 0.06, -0.26, "#33383a r0.5", 0.012), b(0.4, 0.03, 0.2, 0, 0.12, -0.5, ALUMINUM, 0.006, turn=[25, 0, 0]),
          b(0.3, 0.012, 0.1, 0, 1.418, 0.0, "#fff3d8 g1.6"), b(0.34, 0.02, 0.14, 0, 1.426, 0.0, ALUMINUM, 0.005), b(0.02, 0.02, 0.02, -0.36, 1.15, -0.4, ALUMINUM), b(0.02, 0.02, 0.02, 0.35, 1.23, -0.42, ALUMINUM)]
    for i in range(4): o.append(b(0.03, 0.3, 0.27, -0.452, 0.14 + 0.36 * (i // 2), -0.12 + 0.31 * (i % 2), CANVAS, 0.012)) # Padding
    o += [b(0.11, 0.09, 0.02, -0.28, 0.6, -0.565, STONE)] + [b(0.085, 0.005, 0.004, -0.28, 0.614 + 0.012 * i, -0.553, DARK) for i in range(6)]
    return prop(o)


def cab_door():
    """Hinged on z 0, reaching to z 0.84."""
    o = [b(0.03, 1.0, 0.83, 0, 0.11, 0.42, SAND, 0.008), b(0.03, 0.1, 0.83, 0, 1.25, 0.42, SAND, 0.008), b(0.03, 0.15, 0.2, 0, 1.105, 0.1, SAND), b(0.03, 0.15, 0.2, 0, 1.105, 0.74, SAND), b(0.006, 0.15, 0.46, 0, 1.105, 0.42, GLASS),
         b(0.04, 0.018, 0.48, 0, 1.09, 0.42, ALUMINUM), b(0.04, 0.018, 0.48, 0, 1.25, 0.42, ALUMINUM), b(0.05, 0.03, 0.14, 0.01, 0.75, 0.74, ALUMINUM, 0.008), b(0.034, 0.08, 0.83, 0, 0.13, 0.42, YELLOW)]
    o += [b(0.036, 0.082, 0.09, 0, 0.129, 0.1 + 0.21 * i, MAGENTA, turn=[0, 0, 0]) for i in range(4)] + [cyl(0.03, 0.1, 0, y, 0, STEEL) for y in (0.25, 1.05)]
    return prop(o)


def bucket():
    """Hangs from y 0.42."""
    return prop([lathe([(0, 0), (0.085, 0), (0.115, 0.2), (0.12, 0.2), (0.12, 0.208)], 0, 0, 0, STEEL, 20), cyl(0.225, 0.004, 0, 0.17, 0, "#3f5a60 r0.05 m0.2"),
                 tube([[0.115 * math.cos(math.pi * i / 10), 0.2 + 0.2 * math.sin(math.pi * i / 10), 0] for i in range(11)], 0.004, ALUMINUM, sides=5), b(0.03, 0.03, 0.03, 0, 0.395, 0, DARK)])


def desk(script, wide, extra=()):
    """The console under a window. Its instruments are on a slope, made by the script."""
    turn = [-62, 0, 0]
    o = [b(wide, 0.28, 0.02, 0, 0.7355, -0.029, IVORY, 0.004, turn=turn), b(wide, 0.74, 0.46, 0, 0.07, -0.08, SAND, 0.012), b(wide - 0.06, 0.07, 0.4, 0, 0, -0.09, DARK), b(wide, 0.02, 0.17, 0, 0.932, -0.235, IVORY), hit(wide, 0.9, 0.46, 0, 0, -0.08)]
    for x in (-wide / 2, wide / 2):
        o.append(prism([(-0.31, 0.8), (-0.31, 0.965), (-0.15, 0.965), (0.15, 0.815), (0.15, 0.8)], 0.02, x, 0, 0, SAND, turn=[0, -90, 0]) | {"at": [rn(x), 0, 0]})
    n = round(wide / 0.55)
    for i in range(n): # Doors with louvers
        x = wide * ((i + 0.5) / n - 0.5)
        o += [b(wide / n - 0.03, 0.62, 0.012, x, 0.13, 0.153, "#ab9670 r0.45", 0.004), b(0.02, 0.09, 0.02, x + wide / n / 2 - 0.05, 0.42, 0.166, ALUMINUM, 0.005)]
        o += [b(wide / n - 0.2, 0.008, 0.008, x, 0.2 + 0.024 * k, 0.16, DARK) for k in range(5)]
    return prop(o + list(extra), script=SCRIPTS + script)


# --- The test cell

def cradle():
    o = [ring(2.02, 0.004, 0.012, YELLOW, 56, sides=4), lathe([(0, 0), (0.46, 0), (0.46, 0.08), (0.36, 0.14), (0.3, 0.6), (0.34, 0.66), (0.34, 0.86), (0.4, 0.88), (0.4, 0.93), (0, 0.93)], 0, 0, 0, STONE, sides=32)]
    for i in range(7): o.append(lathe([(0.33, 0), (0.365, 0.012), (0.365, 0.024), (0.33, 0.036)], 0, 0.16 + 0.042 * i, 0, COPPER, 28)) # Windings
    for i in range(6):
        a = T * (i + 0.5) / 6
        x, z = 0.46 * math.cos(a), 0.46 * math.sin(a)
        o += [cyl(0.13, 0.32, x, 0.06, z, "#3a2f26 r0.4"), cyl(0.15, 0.03, x, 0.38, z, ALUMINUM), cyl(0.04, 0.06, x, 0.41, z, BRASS), tube([[x, 0.46, z], [x * 0.98, 0.56, z * 0.98], [x * 0.76, 0.62, z * 0.76]], 0.008, "#8a2f22 r0.5", sides=6)]
    for x in (-0.37, 0.37): # The yoke that holds the rings
        o += [b(0.06, 0.5, 0.1, x, 0.9, 0, ALUMINUM, 0.015), xcyl(0.07, 0.09, x, 1.36, 0, BRASS)]
    for i, (x, z) in enumerate(((-0.05, -1), (0.0, -1), (0.05, -1))): o.append(tube([[x, 0.03, -0.44], [x * 2, 0.02, -1.0], [x * 3, 0.02, -2.75]], 0.018, RUBBER, sides=6))
    for a in (20, -20, 58, -58, 94, -94, 136, -136):
        x, z = 1.55 * math.sin(math.radians(a)), 1.55 * math.cos(math.radians(a))
        o += [lathe([(0, 0), (0.3, 0), (0.3, 0.045), (0.285, 0.058), (0, 0.058)], x, 0, z, IVORY, 28), ring(0.29, 0.03, 0.006, MAGENTA, 28, sides=4) | {"at": [rn(x), 0, rn(z)]}]
    o.append(s(0.9, 1.0, 0.9, 0, 0, 0, "none"))
    return prop(o, script=SCRIPTS + "cell", lods=True)


def gimbal(r, i):
    o = [hoop(r, 0.013, [ALUMINUM, BRASS, ALUMINUM][i], 40)]
    for k in range(2):
        a = math.pi * k + (0 if i % 2 else math.pi / 2)
        o.append(sph(0.045, 0.045, 0.045, r * math.cos(a), r * math.sin(a) - 0.022, 0, STEEL, 12))
    o += [b(0.02, 0.03, 0.04, r * math.cos(T * k / 12), r * math.sin(T * k / 12) - 0.015, 0, COPPER, turn=[0, 0, 30 * k]) for k in range(12) if k % 3]
    return prop(o, merge=True)


def things():
    apple = [(0, 0.008), (0.02, 0), (0.034, 0.012), (0.045, 0.045), (0.042, 0.068), (0.025, 0.082), (0.008, 0.074), (0, 0.07)]
    k = {}
    k["feather"] = prop([prism([(-0.004, 0), (0.004, 0), (0.018, 0.05), (0.022, 0.1), (0.016, 0.16), (0.002, 0.2), (-0.014, 0.165), (-0.021, 0.11), (-0.016, 0.055)], 0.003, 0, -0.092, 0, "#efece2 r0.95", turn=[90, 0, 0]), b(0.003, 0.003, 0.2, 0, 0.009, 0, "#b9ad8e r0.8")], merge=True)
    k["ball"] = prop([sph(0.05, 0.05, 0.05, 0, 0, 0, "#f3f1ea r0.4", 18)], merge=True)
    k["apple"] = prop([lathe(apple, 0, 0, 0, "#a8281f r0.3"), cyl(0.004, 0.026, 0.002, 0.066, 0, "#4a3520 r0.8", turn=[0, 0, -12]), sph(0.03, 0.004, 0.014, 0.016, 0.086, 0, "#4f7a34 r0.6", 10)], merge=True)
    k["hammer"] = prop([xcyl(0.026, 0.3, -0.01, 0.025, 0.0, WOOD), b(0.028, 0.028, 0.075, 0.125, 0.011, 0.0, STEEL, 0.004), zcyl(0.034, 0.03, 0.125, 0.025, 0.045, STEEL), prism([(-0.016, -0.014), (0.016, -0.014), (0.012, 0.014), (-0.012, 0.014)], 0.05, 0.125, 0.025, -0.055, STEEL)], merge=True)
    k["mug"] = prop([lathe([(0, 0), (0.036, 0), (0.04, 0.006), (0.04, 0.094), (0.037, 0.098), (0.034, 0.094), (0.034, 0.05), (0, 0.05)], 0, 0, 0, "#f2efe6 r0.25"), cyl(0.066, 0.002, 0, 0.066, 0, "#2a1a10 r0.1"),
                     tube([[0.038, 0.078, 0], [0.06, 0.078, 0], [0.068, 0.06, 0], [0.064, 0.036, 0], [0.039, 0.024, 0]], 0.005, "#f2efe6 r0.25"), b(0.05, 0.004, 0.08, 0, 0.074, 0, "#3f6a8a r0.3")], merge=True)
    k["mug"]["boxes"].pop() # No stripe after all: it is a plain one
    k["brick"] = prop([b(0.2, 0.062, 0.095, 0, 0, 0, "#9c4a34 r0.95", 0.004), b(0.14, 0.004, 0.05, 0, 0.06, 0, "#7e3a28 r0.95", 0.001)], merge=True)
    legs = [b(0.03, 0.43, 0.03, x, 0, z, WOOD, 0.008) for x in (-0.17, 0.17) for z in (-0.17, 0.17)]
    k["chair"] = prop(legs + [b(0.4, 0.03, 0.4, 0, 0.43, 0, WOOD, 0.012), b(0.03, 0.4, 0.025, -0.17, 0.44, -0.18, WOOD, 0.008, turn=[-6, 0, 0]), b(0.03, 0.4, 0.025, 0.17, 0.44, -0.18, WOOD, 0.008, turn=[-6, 0, 0]),
                              b(0.38, 0.09, 0.018, 0, 0.72, -0.198, WOOD, 0.008), b(0.38, 0.06, 0.016, 0, 0.58, -0.186, WOOD, 0.007), b(0.32, 0.02, 0.02, 0, 0.18, 0.17, WOOD), b(0.02, 0.02, 0.32, 0.17, 0.22, 0, WOOD), b(0.02, 0.02, 0.32, -0.17, 0.22, 0, WOOD)], merge=True)
    iron = "#3a3b3d r0.5 m0.7"
    k["anvil"] = prop([b(0.24, 0.05, 0.16, 0, 0, 0, iron, 0.008), prism([(-0.1, 0), (0.1, 0), (0.05, 0.04), (0.045, 0.08), (0.1, 0.12), (-0.1, 0.12), (-0.045, 0.08), (-0.05, 0.04)], 0.1, 0, 0.045, 0, iron), b(0.24, 0.08, 0.1, 0.02, 0.16, 0, iron, 0.004),
                       b(0.08, 0.05, 0.08, 0.17, 0.185, 0, iron, 0.004), lathe([(0, 0), (0.042, 0), (0.036, 0.05), (0.02, 0.1), (0.004, 0.13), (0, 0.13)], -0.163, 0.135, 0, iron, 16, turn=[0, 0, 90])], merge=True)
    return {"lab_physics_thing_" + n: v for n, v in k.items()}


def cage():
    """Round the space where down may vary. From the cradle's middle: x -2.35 to 2.3, z -2.95 to 2.72."""
    west, north, east, south, high = -2.35, -2.95, 2.3, 2.72, 3.5
    o = [s(0.06, 1.12, south - north, west, 0, (north + south) / 2, "none"), s(east - west, 1.12, 0.06, (west + east) / 2, 0, south, "none")]
    posts = [(west, z) for z in (-2.9, -1.0, 0.86, south)] + [(x, south) for x in (-1.32, 1.36, 2.24)]
    for x, z in posts:
        o += [b(0.055, high, 0.055, x, 0, z, YELLOW, 0.01), b(0.14, 0.015, 0.14, x, 0, z, STEEL), b(0.14, 0.015, 0.14, x, high - 0.015, z, STEEL)] + [b(0.058, 0.09, 0.058, x, 0.3 + 0.3 * i, z, MAGENTA) for i in range(3)]
    for y in (0.12, 1.06, 2.2):
        o += [b(0.03, 0.03, south - north, west, y, (north + south) / 2, ALUMINUM), b(east - west, 0.03, 0.03, (west + east) / 2, y, south, ALUMINUM)]
    n = 26
    o += [b(0.005, high - 0.15, 0.005, west, 0.12, north + (south - north) * (i + 0.5) / n, STEEL) for i in range(n)]
    for i in range(22): # Left open before the window, but for three wires
        x = west + (east - west) * (i + 0.5) / 22
        if not -1.32 < x < 1.36: o.append(b(0.005, high - 0.15, 0.005, x, 0.12, south, STEEL))
    o += [b(2.68, 0.004, 0.004, 0.02, y, south, STEEL) for y in (0.45, 0.76, 2.8)]
    # Padding, buttoned
    for i in range(4):
        z = -2.13 + 1.4 * i
        o += [b(0.13, 1.1, 1.36, 2.225, 0.05 + 1.14 * j, z, CANVAS, 0.05) for j in range(3)]
        o += [b(1.42, 0.09, 1.36, -1.6 + 1.46 * j, high - 0.09, z, CANVAS, 0.04) for j in range(3) if (i, j) != (1, 0) and (i, j) != (2, 0)]
        o += [xcyl(0.035, 0.015, 2.158, 0.6 + 1.14 * j, z, BRASS) for j in range(3)]
    return prop(o)


# --- The bench, and what stands on it

def island(long):
    o = [b(long, 0.045, 0.84, 0, 0.875, 0, TOPS, 0.01), s(long - 0.08, 0.8, 0.7, 0, 0.075, 0, SAND), b(long - 0.16, 0.075, 0.62, 0, 0, 0, DARK), hit(long, 0.92, 0.84, 0, 0, 0)]
    n = round(long / 0.55)
    for side in (1, -1):
        for i in range(n):
            x, w = (long - 0.08) * ((i + 0.5) / n - 0.5), (long - 0.08) / n
            if (i + side) % 3 == 0: o += [b(w - 0.02, 0.23, 0.014, x, 0.1 + 0.25 * k, 0.355 * side, "#ab9670 r0.45", 0.004) for k in range(3)] + [b(0.12, 0.018, 0.022, x, 0.24 + 0.25 * k, 0.37 * side, ALUMINUM, 0.005) for k in range(3)]
            else: o += [b(w - 0.02, 0.73, 0.014, x, 0.1, 0.355 * side, "#ab9670 r0.45", 0.004), b(0.018, 0.12, 0.022, x + (w / 2 - 0.06) * (1 if i % 2 else -1), 0.62, 0.37 * side, ALUMINUM, 0.005)]
    return prop(o)


def wall_bench(long):
    o = [b(long, 0.045, 0.66, 0, 0.875, 0, TOPS, 0.01), s(long - 0.06, 0.8, 0.56, 0, 0.075, -0.02, SAND), b(long - 0.1, 0.075, 0.48, 0, 0, -0.04, DARK), b(long, 0.1, 0.02, 0, 0.92, -0.32, TOPS), hit(long, 0.92, 0.66, 0, 0, 0)]
    n = round(long / 0.55)
    for i in range(n):
        x, w = (long - 0.06) * ((i + 0.5) / n - 0.5), (long - 0.06) / n
        if i % 4 == 1: o += [b(w - 0.02, 0.23, 0.014, x, 0.1 + 0.25 * k, 0.265, "#ab9670 r0.45", 0.004) for k in range(3)] + [b(0.12, 0.018, 0.022, x, 0.24 + 0.25 * k, 0.28, ALUMINUM, 0.005) for k in range(3)]
        else: o += [b(w - 0.02, 0.73, 0.014, x, 0.1, 0.265, "#ab9670 r0.45", 0.004), b(0.018, 0.12, 0.022, x + (w / 2 - 0.06) * (1 if i % 2 else -1), 0.62, 0.28, ALUMINUM, 0.005)]
    for i in range(3): # Sockets along the back
        x = long * (0.2 + 0.3 * i - 0.5)
        o += [b(0.12, 0.08, 0.015, x, 1.06, -0.322, IVORY, 0.004)] + [b(0.006, 0.02, 0.004, x + dx, 1.09, -0.313, DARK) for dx in (-0.036, -0.022, 0.022, 0.036)]
    return prop(o)


def shelf(long):
    """On the wall: two boards of jars, boxes and books. Origin on the wall at its lower board."""
    o = []
    dice = __import__("random").Random(5)
    for y in (0, 0.36): o.append(b(long, 0.022, 0.24, 0, y, 0.12, WOOD, 0.004))
    for x in (-long / 2 + 0.1, 0, long / 2 - 0.1): o += [b(0.022, 0.62, 0.02, x, -0.12, 0.01, STEEL), b(0.018, 0.016, 0.22, x, -0.016, 0.12, STEEL), b(0.018, 0.016, 0.22, x, 0.344, 0.12, STEEL)]
    books = ["#6b2f28 r0.8", "#2f4a3e r0.8", "#31425e r0.8", "#8a6a34 r0.8", "#4a3f38 r0.8", "#7a7565 r0.8"]
    for y in (0.022, 0.382):
        x = -long / 2 + 0.06
        while x < long / 2 - 0.16:
            kind = dice.random()
            if kind < 0.45: # A few books, one leaning
                for i in range(dice.randint(3, 6)):
                    w, h = dice.uniform(0.022, 0.045), dice.uniform(0.2, 0.27)
                    if x + w > long / 2 - 0.05: break
                    o += [b(w, h, 0.17, x + w / 2, y, 0.12, dice.choice(books), 0.003), b(w * 0.7, 0.012, 0.172, x + w / 2, y + h * 0.72, 0.12, "#c9a860 r0.4 m0.6")]
                    x += w + 0.002
                x += 0.05
            elif kind < 0.75: # Jars
                for i in range(dice.randint(2, 3)):
                    if x + 0.1 > long / 2: break
                    h, m = dice.uniform(0.12, 0.17), dice.choice(["#6a3a1c r0.12", "#d9d6c8 r0.3", "#4a5a4a r0.15"])
                    o += [lathe([(0, 0), (0.04, 0), (0.042, 0.005), (0.042, h - 0.03), (0.024, h - 0.012), (0.024, h), (0, h)], x + 0.045, y, 0.11, m, 14), cyl(0.054, 0.022, x + 0.045, y + h, 0.11, BAKELITE), b(0.05, 0.045, 0.002, x + 0.045, y + h * 0.3, 0.153, PAPER)]
                    x += 0.1
                x += 0.03
            else: # A box of slides or a meter
                w = dice.uniform(0.14, 0.2)
                o += [b(w, 0.13, 0.16, x + w / 2, y, 0.11, dice.choice([IVORY, STONE, "#6d5a3e r0.8"]), 0.006), b(w * 0.5, 0.04, 0.003, x + w / 2, y + 0.05, 0.191, PAPER), b(0.03, 0.012, 0.01, x + w / 2, y + 0.02, 0.193, BRASS)]
                x += w + 0.05
    return prop(o)


def chamber():
    o = [b(0.46, 0.13, 0.42, 0, 0.012, 0, SAND, 0.018), lathe([(0.17, 0), (0.185, 0), (0.185, 0.05), (0.172, 0.056), (0.166, 0.04)], 0, 0.142, 0, ALUMINUM, 40), lathe([(0.163, 0), (0.166, 0.07)], 0, 0.196, 0, "#cfe0e0 r0.05 a0.14", 32),
         lathe([(0.158, 0), (0.176, 0), (0.176, 0.012), (0.158, 0.012)], 0, 0.262, 0, ALUMINUM, 40), b(0.09, 0.1, 0.16, 0.265, 0.13, -0.06, DARK, 0.01), b(0.006, 0.05, 0.12, 0.218, 0.165, -0.06, "#fff3d8 g1.4"),
         cyl(0.034, 0.02, 0.2, 0.142, 0.2 - 0.02, BAKELITE), b(0.12, 0.03, 0.003, -0.05, 0.06, 0.211, CREAM), b(0.16, 0.006, 0.02, -0.255, 0.092, 0, STEEL)]
    o += [cyl(0.03, 0.014, x, 0, z, RUBBER) for x in (-0.2, 0.2) for z in (-0.17, 0.17)] + screws([(-0.2, 0.12), (0.2, 0.12), (-0.2, 0.035), (0.2, 0.035)], 0.211)
    o.append(b(0.52, 0.27, 0.42, 0, 0, 0, "none", solid=True))
    return prop(o, script=SCRIPTS + "chamber")


def pendulums():
    o = [b(1.12, 0.022, 0.3, 0, 0, 0, WOOD, 0.006), b(1.06, 0.022, 0.03, 0, 0.655, 0, WOOD, 0.005)] + [b(0.026, 0.64, 0.03, x, 0.02, 0, WOOD, 0.005) for x in (-0.52, 0.52)]
    o += [b(0.02, 0.36, 0.02, x, 0.0, 0.0, WOOD, turn=[26 * sgn, 0, 0]) for x in (-0.52, 0.52) for sgn in (1, -1)] + [cyl(0.008, 0.02, (i / 11 - 0.5) * 0.92, 0.677, 0, BRASS) for i in range(12)]
    return prop(o, script=SCRIPTS + "pendulums")


def newton():
    o = [b(0.27, 0.022, 0.17, 0, 0, 0, BAKELITE, 0.006)]
    for z in (-0.055, 0.055): o.append(tube([[-0.12, 0.02, z], [-0.12, 0.215, z], [-0.11, 0.225, z], [0.11, 0.225, z], [0.12, 0.215, z], [0.12, 0.02, z]], 0.004, CHROME))
    return prop(o, script=SCRIPTS + "newton", merge=True)


def gyro():
    return prop([b(0.6, 0.022, 0.32, -0.09, 0, 0, WOOD, 0.006), cyl(0.024, 0.76, -0.33, 0.02, 0, ALUMINUM), xcyl(0.016, 0.36, -0.17, 0.76, 0, ALUMINUM), cyl(0.05, 0.03, -0.33, 0.02, 0, DARK), b(0.05, 0.04, 0.04, -0.33, 0.74, 0, DARK, 0.006), cyl(0.002, 0.26, 0, 0.5, 0, "#d8d2c0 r0.9")], script=SCRIPTS + "gyro")


def wheel():
    """Its axle lies along x."""
    circle = lambda r, rad, mat, n: tube([[0, r * math.sin(T * i / n), r * math.cos(T * i / n)] for i in range(n + 1)], rad, mat, sides=8)
    return prop([circle(0.17, 0.013, RUBBER, 36), circle(0.156, 0.007, CHROME, 36), xcyl(0.034, 0.05, 0, 0, 0, ALUMINUM)] + [b(0.0024, 0.15, 0.0024, 0.012 * (-1) ** i, 0.078 * math.cos(T * i / 14) - 0.075, 0.078 * math.sin(T * i / 14), CHROME, turn=[360 * i / 14, 0, 0]) for i in range(14)], merge=True)


def fall():
    return prop([b(0.72, 0.025, 0.24, 0.14, 0, 0, WOOD, 0.006), b(0.03, 0.72, 0.03, 0, 0.02, -0.085, ALUMINUM, 0.004), zcyl(0.05, 0.05, 0, 0.66, -0.062, BRASS), b(0.2, 0.11, 0.15, 0.42, 0.025, 0, STONE, 0.012), cyl(0.09, 0.12, 0.42, 0.13, -0.03, STONE), b(0.13, 0.13, 0.012, 0.42, 0.135, 0.076, STONE, 0.004),
                 tube([[0.32, 0.08, 0], [0.2, 0.05, -0.02], [0.08, 0.07, -0.08], [0.02, 0.3, -0.1], [0.02, 0.6, -0.1], [0, 0.66, -0.08]], 0.008, "#7a3a2a r0.6")], script=SCRIPTS + "fall")


def magnet():
    def pipe(x, mat): # A pipe with a slot, open toward +Z
        out = [(0.03 * math.cos(math.radians(a)), 0.03 * math.sin(math.radians(a))) for a in range(118, 423, 16)]
        inner = [(0.024 * math.cos(math.radians(a)), 0.024 * math.sin(math.radians(a))) for a in range(422, 117, -16)]
        return prism(out + inner, 0.98, x, 0.62, 0, mat, turn=[90, 0, 0])
    o = [b(0.38, 0.09, 0.16, 0, 0, 0, WOOD, 0.008), b(0.3, 0.012, 0.1, 0, 0.088, 0, "#5c6b52 r0.95"), b(0.34, 0.02, 0.02, 0, 0.75, -0.045, STEEL), b(0.02, 0.95, 0.02, 0, 0.09, -0.045, STEEL), pipe(-0.09, "#cfc8b2 r0.4"), pipe(0.09, COPPER)]
    return prop(o, script=SCRIPTS + "magnet")


def double():
    return prop([zcyl(1.0, 0.012, 0, 0, 0.006, DARK), zcyl(1.04, 0.008, 0, 0, 0.004, ALUMINUM), zcyl(0.05, 0.02, 0, 0, 0.02, BRASS)], script=SCRIPTS + "double", merge=True)


def rule():
    return prop([b(0.9, 0.02, 0.17, 0, 0, 0, WOOD, 0.005)] + [prism([(-0.07, 0.02), (0.07, 0.02), (0.05, 0.06), (-0.045, 0.165)], 0.02, 0, 0, 0, WOOD, turn=[0, -90, 0]) | {"at": [x, 0, 0]} for x in (-0.36, 0.36)], script=SCRIPTS + "rule", merge=True)


def elements():
    w, h = 1.5, 0.9375
    return prop([b(w, h, 0.01, 0, -h / 2, 0.005, CREAM), xcyl(0.035, w + 0.08, 0, h / 2 + 0.01, 0.018, WOOD), xcyl(0.035, w + 0.08, 0, -h / 2 - 0.01, 0.018, WOOD)] + [sph(0.045, 0.045, 0.045, x * (w / 2 + 0.05), y * (h / 2 + 0.01) - 0.022, 0.018, BRASS, 12) for x in (-1, 1) for y in (-1, 1)]
                + [tube([[-0.3, h / 2 + 0.02, 0.018], [0, h / 2 + 0.16, 0.012], [0.3, h / 2 + 0.02, 0.018]], 0.002, "#d8d2c0 r0.9", sides=4)], script=SCRIPTS + "elements")


def spectra():
    x, y = 0.12, 0.25
    o = [b(0.86, 0.03, 0.24, 0, 0, 0, BAKELITE, 0.008), b(0.09, 0.09, 0.09, -0.27, 0.03, 0.02, DARK, 0.008), b(0.09, 0.05, 0.07, -0.27, 0.32, 0.02, DARK, 0.008), cyl(0.016, 0.3, -0.33, 0.03, -0.03, ALUMINUM), b(0.07, 0.012, 0.05, -0.3, 0.34, -0.01, ALUMINUM),
         prism([(-0.035, 0), (0.035, 0), (0, 0.06)], 0.07, -0.17, 0.19, 0.02, "#cfe0e4 r0.05 a0.3"), cyl(0.05, 0.16, -0.17, 0.03, 0.02, ALUMINUM), b(0.52, 0.22, 0.02, x, y - 0.12, 0.0, DARK, 0.004), b(0.48, 0.11, 0.004, x, y - 0.052, 0.011, "#060606 r0.9")]
    o += [b(0.02, 0.3, 0.02, x + dx, 0.03, -0.015, ALUMINUM) for dx in (-0.22, 0.22)] + [b(0.24, 0.05, 0.012, x, 0.06, 0.084, CREAM, 0.003)]
    return prop(o, script=SCRIPTS + "spectra")


def tunnel():
    y, hx, hy = 1.32, 0.62, 0.25
    o = [lathe([(0.29, 0), (0.29, 0.1), (0.3, 0.3), (0.35, 0.55), (0.44, 0.78), (0.47, 0.8), (0.47, 0.86), (0.44, 0.88)], -1.07, y - 0.44, 0, SAND, 32, turn=[0, 0, 90]), xcyl(0.86, 0.01, -1.475, y, 0, DARK)]
    o += [b(0.02, 0.86, 0.008, -1.486, y - 0.43, -0.36 + 0.09 * i, STEEL) for i in range(1, 8)] + [b(0.02, 0.008, 0.8, -1.487, y - 0.36 + 0.09 * i, 0, STEEL) for i in range(9)] # Screens that smooth the air
    o += [lathe([(0.29, 0), (0.3, 0.05), (0.39, 0.66), (0.42, 0.68), (0.42, 0.95), (0.4, 0.96)], 1.12, y - 0.48, 0, SAND, 32, turn=[0, 0, -90]), xcyl(0.8, 0.01, 1.4, y, 0, DARK), xcyl(0.12, 0.14, 1.5, y, 0, DARK)]
    o += [b(0.012, 0.8, 0.012, 1.6, y - 0.4, z, STEEL) for z in (-0.2, 0, 0.2)] + [b(0.012, 0.012, 0.78, 1.6, y - 0.006 + dy, 0, STEEL) for dy in (-0.2, 0.2)]
    # The part with the window
    o += [b(2 * hx + 0.1, 0.05, 0.46, 0, y + hy, 0, IVORY, 0.01), b(2 * hx + 0.1, 0.05, 0.46, 0, y - hy - 0.05, 0, IVORY, 0.01), b(2 * hx + 0.1, 2 * hy, 0.03, 0, y - hy, -0.2, DARK), b(2 * hx, 2 * hy, 0.006, 0, y - hy, 0.205, GLASS)]
    o += [b(0.05, 2 * hy + 0.02, 0.46, x, y - hy - 0.01, 0, IVORY, 0.01) for x in (-hx - 0.025, hx + 0.025)] + [b(0.02, 0.05, 0.03, x, y + hy - 0.02, 0.23, STEEL, 0.004) for x in (-0.45, -0.15, 0.15, 0.45)] + [b(1.1, 0.012, 0.04, 0, y + hy - 0.012, 0.06, "#fff3d8 g1.8")]
    o += [b(0.012, 2 * hy * 0.9, 0.02, -hx + 0.02, y - hy * 0.9, 0, BRASS)] + [xcyl(0.008, 0.05, -hx + 0.04, y + hy * 0.86 * (2 * i / 14 - 1), 0, BRASS) for i in range(15)] # The smoke rake
    # Stand, dials and a reel that hands down the models
    o += [b(1.4, 0.62, 0.5, 0, 0.08, 0, SAND, 0.012), b(1.34, 0.08, 0.44, 0, 0, 0, DARK), b(1.4, 0.26, 0.3, 0, 0.71, 0.1, SAND, 0.012), b(0.76, 0.2, 0.012, 0, 0.73, 0.376 - 0.004, IVORY, 0.004), b(0.7, 0.2, 0.3, 0, 0.73, 0.23, SAND, 0.01), b(0.24, 0.3, 0.04, 0, 0.88, 0, STONE), hit(1.4, 1.6, 0.5, 0, 0, 0), hit(3.2, 1.75, 0.6, 0, 0, -0.05)]
    for x in (-1.3, 1.3): o += [b(0.05, y - 0.4, 0.05, x, 0, z, STEEL) for z in (-0.25, 0.25)] + [b(0.05, 0.05, 0.55, x, 0.86, 0, STEEL), b(0.05, 0.04, 0.55, x, 0.2, 0, STEEL)]
    o += [b(0.26, 0.24, 0.12, -0.98, 1.29, 0.32, STONE, 0.012), zcyl(0.2, 0.02, -0.98, 1.41, 0.388, IVORY), zcyl(0.04, 0.04, -0.98, 1.41, 0.4, BAKELITE)] + [zcyl(0.036, 0.012, -0.98 + 0.066 * math.cos(T * i / 4 + 0.78), 1.41 + 0.066 * math.sin(T * i / 4 + 0.78), 0.4, ["#c8402c r0.4", "#9c4a34 r0.9", CREAM, CHROME][i]) for i in range(4)]
    o += [b(0.5, 0.07, 0.012, -0.98, 1.695, 0.352, CREAM, 0.003), b(0.02, 0.5, 0.02, -0.98, 1.2, 0.32, STEEL)]
    return prop(o, script=SCRIPTS + "tunnel", lods=True)


def generator():
    o = [b(0.72, 0.34, 0.6, 0, 0, 0, SAND, 0.02), cyl(0.28, 1.2, 0, 0.34, 0, "#6b4226 r0.25"), lathe([(0.2, 0), (0.24, 0.01), (0.24, 0.05), (0.15, 0.07)], 0, 0.34, 0, ALUMINUM, 28)]
    o += [lathe([(0.145, 0), (0.16, 0.012), (0.145, 0.024)], 0, 0.5 + 0.12 * i, 0, ALUMINUM, 24) for i in range(8)] # Rings that share the voltage out
    o += [lathe([(0.0, 0.0), (0.15, 0.0), (0.18, 0.02), (0.2, 0.05), (0.27, 0.118), (0.33, 0.2), (0.365, 0.31), (0.37, 0.37), (0.36, 0.45), (0.32, 0.555), (0.25, 0.643), (0.15, 0.708), (0.05, 0.737), (0, 0.74)], 0, 1.49, 0, "#c6c9ca r0.16 m0.95", 40)]
    o += [cyl(0.05, 1.98, 0.86, 0, 0, STEEL), cyl(0.2, 0.03, 0.86, 0, 0, DARK), b(0.07, 0.09, 0.07, 0.86, 1.815, 0, DARK, 0.01), tube([[0.86, 0.04, 0.0], [0.6, 0.012, 0.3], [0.3, 0.05, 0.31]], 0.012, COPPER, sides=6)]
    o += [zcyl(0.15, 0.2, 0.18, 0.18, 0.33, DARK), zcyl(0.07, 0.24, -0.2, 0.2, 0.32, STEEL)] + [b(0.24, 0.008, 0.012, -0.02, 0.1 + 0.03 * i, 0.302, DARK) for i in range(3)]
    o += [ring(1.0, 0.98, 0.02, YELLOW, 40), ring(1.0, 0.52, 0.012, ALUMINUM, 40), ring(1.0, 0.012, 0.012, MAGENTA, 40, sides=4)]
    for i in range(8):
        a = T * (i + 0.5) / 8
        o += [cyl(0.04, 0.98, math.cos(a), 0, math.sin(a), ALUMINUM), cyl(0.1, 0.012, math.cos(a), 0, math.sin(a), STEEL)]
    o += [b(0.46, 0.24, 0.05, 0, 0.88, 1.0, IVORY, 0.012, turn=[-43, 0, 0]), b(0.4, 0.86, 0.1, 0, 0, 0.99, SAND, 0.012), cyl(1.98, 1.0, 0, 0, 0, "none", solid=True)]
    return prop(o, script=SCRIPTS + "generator", lods=True)


def board():
    w, h, y = 2.6, 1.15, 1.55
    o = [b(w, h, 0.02, 0, y - h / 2, 0.018, SLATE), b(w + 0.12, 0.06, 0.04, 0, y + h / 2, 0.02, WOOD, 0.008), b(w + 0.12, 0.06, 0.04, 0, y - h / 2 - 0.06, 0.02, WOOD, 0.008), b(w + 0.12, 0.014, 0.1, 0, y - h / 2 - 0.07, 0.07, WOOD, 0.004), b(w + 0.12, 0.02, 0.01, 0, y - h / 2 - 0.06, 0.118, WOOD)]
    o += [b(0.06, h, 0.04, x, y - h / 2, 0.02, WOOD, 0.006) for x in (-w / 2 - 0.03, w / 2 + 0.03)]
    o += [xcyl(0.011, 0.07 - 0.008 * i, -0.9 + 0.13 * i, y - h / 2 - 0.05, 0.07, ["#f1efe4 r0.95", "#f1efe4 r0.95", "#efd76a r0.95", "#e79a9a r0.95", "#9cc3e0 r0.95"][i]) for i in range(5)] + [b(0.13, 0.03, 0.05, 0.7, y - h / 2 - 0.056, 0.07, "#3b3d44 r0.95", 0.004), b(0.13, 0.014, 0.05, 0.7, y - h / 2 - 0.026, 0.07, WOOD, 0.003)]
    return prop(o, script=SCRIPTS + "board")


def vail_desk():
    o = [b(1.62, 0.035, 0.78, 0, 0.725, 0, "#5d5f58 r0.6", 0.008), s(0.44, 0.66, 0.66, 0.54, 0.06, 0, STONE), s(0.44, 0.66, 0.66, -0.54, 0.06, 0, STONE), b(1.5, 0.06, 0.6, 0, 0, -0.02, DARK), b(0.7, 0.5, 0.02, 0, 0.22, -0.31, STONE), hit(1.62, 0.76, 0.78, 0, 0, 0) | {"size": [1.62, 0.1, 0.78], "at": [0, 0.66, 0]}]
    for x, ys in ((0.54, ((0.1, 0.26),)), (-0.54, ((0.1, 0.26), (0.38, 0.32)))): # Drawers that stay shut
        o += [b(0.39, h, 0.014, x, y, 0.336, "#9a988c r0.5", 0.004) for y, h in ys] + [b(0.11, 0.018, 0.022, x, y + h - 0.06, 0.35, ALUMINUM, 0.005) for y, h in ys]
    lx, lz = -0.6, -0.2
    o += [lathe([(0, 0), (0.085, 0), (0.085, 0.012), (0.03, 0.026), (0, 0.026)], lx, 0.76, lz, BAKELITE), tube([[lx, 0.78, lz], [lx, 0.98, lz], [lx + 0.02, 1.09, lz + 0.02], [lx + 0.07, 1.13, lz + 0.065], [lx + 0.1, 1.12, lz + 0.09]], 0.007, BRASS), lathe([(0.085, 0), (0.09, 0), (0.05, 0.06), (0.024, 0.085), (0, 0.09)], lx + 0.1, 1.06, lz + 0.09, "#4c5a49 r0.4", 28), lathe([(0.02, 0.085), (0.046, 0.058), (0.085, 0.001)][::-1], lx + 0.1, 1.06, lz + 0.09, CREAM, 28)]
    mx, mz = 0.5, -0.12
    o += [b(0.3, 0.085, 0.24, mx, 0.76, mz, "#6d6f69 r0.45", 0.014), b(0.07, 0.006, 0.17, mx + 0.09, 0.845, mz, IVORY, 0.002), tube([[mx + 0.13, 0.8, mz - 0.08], [mx + 0.2, 0.77, mz], [mx + 0.18, 0.77, mz + 0.15], [mx + 0.05, 0.775, mz + 0.24]], 0.004, BAKELITE, sides=6), b(0.05, 0.03, 0.09, mx + 0.02, 0.762, mz + 0.26, BAKELITE, 0.01)]
    o += [b(0.24, 0.05, 0.31, -0.28, 0.76, -0.2, "#4a463c r0.6", 0.004), b(0.21, 0.03, 0.28, -0.28, 0.781, -0.2, PAPER), lathe([(0, 0), (0.036, 0), (0.038, 0.09), (0.035, 0.094), (0.033, 0.03), (0, 0.03)], 0.16, 0.76, -0.24, "#4c5a49 r0.4", 16)] # Papers and pencils
    o += [cyl(0.007, 0.17, 0.16 + 0.018 * math.cos(i * 2.1), 0.785, -0.24 + 0.018 * math.sin(i * 2.1), ["#c9a13a r0.5", "#c9a13a r0.5", "#8a2f22 r0.5"][i], turn=[8 * math.sin(i * 2.1), 0, -8 * math.cos(i * 2.1)]) for i in range(3)]
    return prop(o, script=SCRIPTS + "desk")


def drawer(which):
    o = [b(0.39, 0.165, 0.016, 0, 0, 0.337, "#9a988c r0.5", 0.004), b(0.11, 0.018, 0.022, 0, 0.1, 0.352, ALUMINUM, 0.005), b(0.35, 0.006, 0.6, 0, 0.01, 0.03, "#7d7c72 r0.6")] + [b(0.006, 0.11, 0.6, x, 0.01, 0.03, "#7d7c72 r0.6") for x in (-0.175, 0.175)]
    if which == 1: o += [b(0.13, 0.04, 0.09, 0.08, 0.018, 0.22, "#a8332a r0.8", 0.003), b(0.1, 0.002, 0.05, 0.08, 0.058, 0.22, PAPER)] + [zcyl(0.008, 0.17, -0.12 + 0.02 * i, 0.022, 0.2, "#c9a13a r0.5") for i in range(5)]
    else: o += [lathe([(0, 0), (0.036, 0), (0.04, 0.09), (0.036, 0.09), (0.034, 0.02), (0, 0.02)], 0.07, 0.018, 0.2, "#3f6a8a r0.25", 20), b(0.12, 0.012, 0.1, -0.09, 0.018, 0.22, "#f2efe6 r0.9", 0.004), zcyl(0.007, 0.12, -0.0, 0.022, 0.12, CHROME)]
    return prop(o, merge=True)


def rack():
    o = [s(0.52, 1.98, 0.5, 0, 0.04, 0, SAND, r=None), b(0.48, 0.04, 0.46, 0, 0, 0, DARK)]
    for y, h, m in ((0.1, 0.5, STONE), (0.62, 0.34, IVORY), (0.98, 0.32, STONE), (1.32, 0.28, IVORY), (1.63, 0.26, STONE)):
        o += [b(0.47, h, 0.012, 0, y, 0.25, m, 0.004)] + screws([(x, y + dy) for x in (-0.22, 0.22) for dy in (0.025, h - 0.025)], 0.258)
    o += [b(0.36, 0.01, 0.01, 0, 0.16 + 0.03 * i, 0.258, DARK) for i in range(13)] + [zcyl(0.05, 0.03, x, 0.72, 0.27, BAKELITE) for x in (-0.14, 0, 0.14)] + [zcyl(0.02, 0.02, -0.16 + 0.08 * i, 0.86, 0.265, BRASS) for i in range(5)] + [b(0.38, 0.05, 0.004, 0, 1.255 - 0.02, 0.257, CREAM)]
    return prop(o, script=SCRIPTS + "rack")


def stool():
    legs = [tube([[0.1 * math.cos(a), 0.6, 0.1 * math.sin(a)], [0.18 * math.cos(a), 0.0, 0.18 * math.sin(a)]], 0.011, ALUMINUM) for a in (T * i / 4 + 0.78 for i in range(4))]
    return prop([lathe([(0, 0), (0.16, 0), (0.175, 0.012), (0.175, 0.03), (0.165, 0.04), (0, 0.036)], 0, 0.6, 0, WOOD), ring(0.153, 0.22, 0.008, ALUMINUM, 24), s(0.32, 0.62, 0.32, 0, 0, 0, "none")] + legs, merge=True, seats=[{"at": [0, 0.64, 0], "size": [0.42, 0.75, 0.42]}])


def chair():
    o = [b(0.46, 0.07, 0.44, 0, 0.4, 0, LEATHER, 0.03), b(0.42, 0.26, 0.05, 0, 0.6, -0.23, LEATHER, 0.022, turn=[-8, 0, 0]), b(0.05, 0.3, 0.014, 0, 0.36, -0.235, ALUMINUM, turn=[-6, 0, 0]), cyl(0.05, 0.28, 0, 0.13, 0, ALUMINUM), s(0.4, 0.42, 0.4, 0, 0, 0, "none")]
    for i in range(4): o += [b(0.27, 0.03, 0.035, 0.13 * math.cos(T * i / 4 + 0.78), 0.085, -0.13 * math.sin(T * i / 4 + 0.78), ALUMINUM, 0.008, turn=[0, math.degrees(T * i / 4 + 0.78), 0]), sph(0.055, 0.055, 0.03, 0.25 * math.cos(T * i / 4 + 0.78), 0, -0.25 * math.sin(T * i / 4 + 0.78), RUBBER, 12)]
    return prop(o, merge=True, seats=[{"at": [0, 0.47, 0.01], "size": [0.5, 0.95, 0.5]}])


def counter():
    return prop([b(0.11, 0.09, 0.21, 0, 0.004, 0, SAND, 0.012), b(0.114, 0.012, 0.214, 0, 0.09, 0, "#a08c66 r0.45", 0.004), tube([[0, 0.1, -0.08], [0, 0.15, -0.07], [0, 0.155, 0.0], [0, 0.15, 0.02], [0, 0.1, 0.03]], 0.007, BAKELITE), xcyl(0.03, 0.02, 0.06, 0.05, 0.06, BAKELITE),
                 zcyl(0.028, 0.15, 0.075, 0.07, -0.01, CHROME), tube([[0.075, 0.07, 0.065], [0.075, 0.06, 0.1], [0.03, 0.03, 0.115], [0, 0.03, 0.105]], 0.004, RUBBER, sides=6), b(0.05, 0.02, 0.002, -0.02, 0.04, 0.106, CREAM)], merge=True)


def castle():
    """Lead bricks, stacked round nothing in particular."""
    o = [s(1.15, 0.84, 0.5, 0, 0, 0, STONE), b(1.19, 0.035, 0.54, 0, 0.84, 0, STEEL, 0.006)]
    lead = ["#6f7276 r0.55 m0.5", "#7b7e82 r0.55 m0.5", "#64676b r0.55 m0.5"]
    for row in range(4):
        for i in range(5):
            x = -0.42 + 0.205 * i + (0.1 if row % 2 else 0)
            if x > 0.45 or (row > 1 and 1 <= i <= 2 and row < 4 and i != 2 + (row == 3)): continue
            o.append(b(0.2, 0.1, 0.1, x, 0.875 + 0.102 * row, 0.05, lead[(i + row) % 3], 0.006))
        o.append(b(0.1, 0.1, 0.2, -0.47, 0.875 + 0.102 * row, -0.11, lead[row % 3], 0.006))
        if row < 3: o.append(b(0.1, 0.1, 0.2, 0.5, 0.875 + 0.102 * row, -0.11, lead[(row + 1) % 3], 0.006))
    o += [b(0.24, 0.01, 0.16, 0, 0.42, 0.252, YELLOW), hit(1.1, 0.4, 0.4, 0, 0.87, 0)]
    return prop(o)


def bottles():
    o = [s(0.9, 1.5, 0.3, 0, 0, 0, "none"), b(1.0, 0.03, 0.03, 0, 1.0, 0.15, STEEL), b(1.0, 0.03, 0.03, 0, 1.0, -0.15, STEEL)]
    for i, m in enumerate(("#5b6b56 r0.45", "#7f8486 r0.45", "#5b6b56 r0.45")):
        x = -0.3 + 0.3 * i
        o += [lathe([(0, 0), (0.115, 0), (0.115, 1.2), (0.09, 1.3), (0.035, 1.35), (0.035, 1.38), (0, 1.38)], x, 0, 0, m, 20), cyl(0.05, 0.07, x, 1.38, 0, BRASS), zcyl(0.08, 0.02, x, 1.43, 0.04, "#8a2f22 r0.5"), b(0.1, 0.14, 0.003, x, 0.85, 0.114, PAPER)]
    return prop(o)


def tray(long):
    """Cables overhead, and what hangs from it."""
    o = [b(long, 0.012, 0.3, 0, 0, 0, STONE)] + [b(long, 0.06, 0.012, 0, 0, z, STONE) for z in (-0.15, 0.15)] + [xcyl(0.024 + 0.008 * (i % 3), long, 0, 0.032, -0.11 + 0.042 * i, [RUBBER, "#6b2f28 r0.7", "#4f5a4a r0.7"][i % 3]) for i in range(6)]
    o += [cyl(0.012, 0.35, x, 0.02, z, STEEL) for x in (-long * 0.4, 0, long * 0.4) for z in (-0.15, 0.15)]
    return prop(o)


def pipes(long):
    return prop([xcyl(d, long, 0, y, 0.05, m) for d, y, m in ((0.05, 0, "#8f8d80 r0.5"), (0.035, 0.09, COPPER), (0.028, 0.15, ALUMINUM))] + [b(0.02, 0.24, 0.09, long * k, -0.05, 0.03, STEEL) for k in (-0.45, -0.15, 0.15, 0.45)])


def clipboard(): return prop([b(0.24, 0.012, 0.33, 0, 0, 0, "#6d4a2c r0.7", 0.003), b(0.1, 0.012, 0.03, 0, 0.012, -0.145, ALUMINUM, 0.003)], merge=True)
def holder(): return prop([b(0.34, 0.44, 0.012, 0, -0.22, 0.006, WOOD, 0.004), b(0.11, 0.03, 0.014, 0, 0.195, 0.014, ALUMINUM, 0.004)], merge=True)


PROPS = {"lab_physics_" + name: made for name, made in {
    "centrifuge": centrifuge(), "arm": arm(), "cab": cab(), "cab_door": cab_door(), "bucket": bucket(),
    "spin_desk": desk("spin_desk", 2.3, [b(0.05, 0.02, 0.12, 0.1, 0.845, 0.12, DARK)]), "cell_desk": desk("cell_desk", 2.2),
    "cradle": cradle(), "ring_1": gimbal(0.31, 0), "ring_2": gimbal(0.26, 1), "ring_3": gimbal(0.21, 2), "cage": cage(),
    "island": island(3.4), "wall_bench": wall_bench(5.4), "shelf": shelf(2.3), "chamber": chamber(), "pendulums": pendulums(), "newton": newton(),
    "gyro": gyro(), "wheel": wheel(), "fall": fall(), "magnet": magnet(), "double": double(), "rule": rule(), "elements": elements(), "spectra": spectra(),
    "tunnel": tunnel(), "generator": generator(), "board": board(), "desk": vail_desk(), "drawer_1": drawer(1), "drawer_2": drawer(2), "rack": rack(), "stool": stool(), "chair": chair(),
    "counter": counter(), "geiger_rest": prop([b(0.24, 0.02, 0.34, 0, 0, 0, WOOD, 0.005)], script=SCRIPTS + "geiger_rest"), "castle": castle(), "bottles": bottles(),
    "tray": tray(7.2), "pipes": pipes(5.0), "clipboard": clipboard(), "holder": holder(), "sign": prop([], script=SCRIPTS + "sign"),
}.items()} | things()

BENCH = 0.92
SPIN, CELL = (7.1, -11.8), (17.55, -12.0)


def place():
    k = lambda id, kind, x, z, yaw=0, y=None, **st: P("physics_" + id, "lab_physics_" + kind, x, z, yaw, y, **st)
    sign = lambda id, name, width, x, z, yaw, y, **st: k("sign_" + id, "sign", x, z, yaw, y, sign_name=name, width=width, **st)
    paper = lambda id, text, x, z, yaw, y, standing=False: P("physics_" + id, "document", x, z, yaw, y, text="lab_physics/" + text, **({"standing": True} if standing else {}))
    south, east, north = -2.305, 19.845, -7.895 # The walls' faces
    props = [
        # The laboratory: the wall with the windows
        k("rack", "rack", 4.42, -7.62), k("spin_desk", "spin_desk", 6.6, -7.62), k("cell_desk", "cell_desk", 17.45, -7.62), k("rack_east", "rack", 19.5, -2.6, 180),
        k("board", "board", 12.5, north, area=[2.602, 1.152]), k("holder_spin", "holder", 8.75, north, 0, 1.6), paper("ride_card", "ride", 8.75, north + 0.016, 0, 1.58, True), sign("expect", "expect", 0.42, 9.35, north, 0, 1.62),
        k("holder_cell", "holder", 15.7, north, 0, 1.6), paper("cell_card", "cell", 15.7, north + 0.016, 0, 1.58, True),
        sign("arm_door", "arm", 0.26, 9.55, north, 0, 1.08), sign("cell_door", "down", 0.26, 15.7, north, 0, 1.15), sign("radiation", "radiation", 0.26, 13.86, -8.105, 180, 1.6),
        # The bench in the middle
        k("island", "island", 7.7, -5.0), k("chamber", "chamber", 6.4, -4.98, 0, BENCH), k("pendulums", "pendulums", 7.62, -4.98, 0, BENCH), k("gyro", "gyro", 9.12, -5.05, 180, BENCH), k("newton", "newton", 8.52, -4.8, 0, BENCH),
        paper("tracks", "tracks", 6.86, -4.78, 8, BENCH + 0.002), k("stool_1", "stool", 6.4, -4.2), k("stool_2", "stool", 7.9, -4.15), k("stool_3", "stool", 8.7, -5.85),
        # Along the south wall
        k("wall_bench", "wall_bench", 8.3, -2.6, 180), k("fall", "fall", 10.35, -2.62, 180, BENCH), k("magnet", "magnet", 9.45, -2.6, 180, BENCH), k("rule", "rule", 7.0, -2.62, 180, BENCH), k("spectra", "spectra", 8.52, -2.62, 180, BENCH), k("geiger", "geiger_rest", 5.86, -2.6, 180, BENCH),
        k("double", "double", 8.5, south, 180, 2.02), k("shelf", "shelf", 6.75, south, 180, 1.72), k("pipes", "pipes", 9.0, south, 180, 3.1),
        k("tunnel", "tunnel", 15.95, -2.74, 180),
        # The generator, and the desk
        k("generator", "generator", 16.3, -5.05, -90), sign("volts", "volts_sign", 0.24, 15.32, -5.45, -90, 0.62), paper("sparks", "sparks", 14.6, -2.75, 170, 0.0) | {"at": [15.6, -7.45], "y": 0.0},
        k("desk", "desk", 19.42, -5.5, -90), k("chair", "chair", 18.62, -5.4, 100), k("elements", "elements", east, -5.35, -90, 1.92), paper("element_note", "element", east - 0.002, -4.22, -90, 1.32, True),
        paper("notebook", "notebook", 19.3, -5.55, -86, 0.762), paper("cabinet", "cabinet", 19.42, -5.86, -98, 0.762), k("tray", "tray", 11.9, -6.9, 0, 3.12),
        # The centrifuge
        k("centrifuge", "centrifuge", *SPIN), sign("arm", "arm", 0.26, SPIN[0] + 2.96, SPIN[1], 90, 0.72), k("bottles", "bottles", 11.7, -14.62), k("tray_spin", "tray", 8.3, -14.4, 0, 3.12), k("clip_log", "clipboard", 11.92, -8.42, 10, 0.92), paper("ride_log", "ride_log", 11.92, -8.41, 10, 0.934), k("log_shelf", "castle", 11.75, -8.4, 180),
        sign("arm_wall", "arm", 0.36, 12.395, -11.8, -90, 1.75), sign("expect_wall", "expect", 0.5, 12.395, -10.9, -90, 1.7),
        # The test cell
        k("cradle", "cradle", *CELL), k("cage", "cage", *CELL), sign("wall", "wall", 0.8, CELL[0] + 2.155, CELL[1] - 0.05, -90, 1.98, plate=False), sign("down", "down", 0.34, CELL[0] - 2.39, CELL[1] + 0.9, -90, 1.6), sign("down_south", "down", 0.34, CELL[0] - 1.32, CELL[1] + 2.75, 0, 1.6),
        sign("ceiling", "ceiling", 0.9, CELL[0] + 0.2, CELL[1] + 2.6, 0, 3.2), k("castle", "castle", 12.85, -12.2, 90), k("bottles_cell", "bottles", 13.2, -14.62), sign("radiation_cell", "radiation", 0.34, 12.605, -10.6, 90, 1.7), k("tray_cell", "tray", 16.2, -8.45, 0, 3.12),
    ]
    props = [p for p in props if p["id"] not in ("physics_sparks", "physics_clip_log", "physics_ride_log")]
    props += [paper("sparks", "sparks", 14.12, -5.05, -90, 0) | {"at": [15.24, -4.6], "y": 0.75, "set": {"text": "lab_physics/sparks", "standing": True}},
              k("clip_log", "clipboard", 11.9, -8.42, 172, 0.875), paper("ride_log", "ride_log", 11.9, -8.41, 172, 0.888)]
    return {"props": props, "lights": [desk_glow("physics_desk_glow", 19.2, -5.1, 1.35, 0.5, 2.6), tubes("physics_cell_tube", 18.4, -10.2, H - 0.12, 0.8, 5.5), tubes("physics_cell_tube_west", 14.0, -11.8, e=0.6, r=5), tubes("physics_spin_tube", 11.2, -11.6, e=0.7, r=5.5, yaw=90), Lt("physics_tunnel_glow", 15.95, -3.0, 1.5, (0.8, 0.1), 0.4, 1.6, WARM, panel=False)]}


def view(name, x, z, yaw, pitch, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
def using(name, prop_name, call=None, look=None, station="Station", **k):
    v = {**view(name, 0, 0, 0, 0), "station": f"Generated/Props/Physics{prop_name}/{station}", "use": True, **k}
    if call: v["call"] = call
    if look: v["look"] = look
    return v


VIEWS = [
    view("room", 4.8, -2.9, 295, -10), view("room_east", 19.0, -7.2, 125, -10), view("bench", 7.7, -3.5, 0, -22), view("south", 8.3, -4.1, 180, -14), view("generator", 14.0, -4.2, 285, 4),
    view("board", 12.5, -5.6, 0, -2), view("desk", 17.5, -4.6, 250, -12), view("spin", 11.9, -9.2, 50, -8), view("spin_gate", 11.6, -11.6, 90, -4), view("cell", 14.2, -9.0, 315, -4), view("windows", 6.6, -5.9, 0, -6),
    using("ride", "Centrifuge", ["hold", 1.0], station="Seat"), using("ride_fast", "Centrifuge", ["hold", 4.8, 100], [0, 0], station="Seat"), using("ride_side", "Centrifuge", ["hold", 3.0, 200], [-70, 8], station="Seat"), using("spin_use", "SpinDesk"),
    using("cell_use", "CellDesk", ["demo", 61]), using("chamber_use", "Chamber", ["demo", 1, True]), using("tunnel_use", "Tunnel", ["demo", 3, 8]), using("rule_use", "Rule"), using("generator_use", "Generator", ["demo"]), using("elements_use", "Elements"),
    view("cell_on", 14.3, -10.2, 300, -2), view("cell_near", 17.6, -8.85, 0, -2), # After cell_use, which leaves the field on
]
