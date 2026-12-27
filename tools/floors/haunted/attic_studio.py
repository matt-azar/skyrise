"""Mr. Finch's studio: the set with its backdrops, the big camera, the darkroom and the wall of sitters."""
import math

from floor_kit import *
from made_things import bound, carton
from haunted._attic_parts import *

ATTIC = 3
K = "haunted_attic_studio_"


def shell():
    out = slope("west", -19.85, 6.3, 9.5, 3.3)
    for z in (2.4, 6.2, 8.4, 10.6, 12.8):
        out.append(beam(-19.85, z, -12.08, z, 3.1))
    # The darkroom is boarded off, with a black curtain to its doorway.
    for x0, x1 in ((-19.85, -15.75), (-14.65, -12.08)):
        out.append(s(x1 - x0, 3.3, 0.05, (x0 + x1) / 2, 0, 3.65, BOARDS))
        for side in (-1, 1):
            out.append(b(x1 - x0, 0.12, 0.02, (x0 + x1) / 2, 0, 3.65 + side * 0.035, WOOD))
            out.append(b(x1 - x0, 0.07, 0.02, (x0 + x1) / 2, 1.02, 3.65 + side * 0.035, WOOD))
    out.append(s(1.1, 1.05, 0.05, -15.2, 2.25, 3.65, BOARDS))
    for x in (-15.75, -14.65):
        out.append(b(0.09, 2.25, 0.09, x, 0, 3.65, WOOD))
    out.append(b(1.3, 0.09, 0.1, -15.2, 2.2, 3.65, WOOD))
    out.append(cyl(0.025, 1.2, -15.2, 1.52, 3.55, BRASS, turn=[0, 0, 90]))
    for i in range(7):
        out.append(cyl(0.085, 2.05, -15.68 + i * 0.045, 0.06, 3.55 + 0.02 * (i % 2), "haunted_velvet_black"))
    return out


def darkroom():
    out = [s(2.5, 0.05, 0.66, 0, 0.84, 0, WOOD, r=0.008), b(2.4, 0.04, 0.56, 0, 0.25, 0, BOARDS), hit(2.5, 0.88, 0.6, 0, 0, 0)]
    out += [b(0.08, 0.84, 0.08, x, 0, z, WOOD) for x in (-1.18, 0, 1.18) for z in (-0.26, 0.26)]
    for x, c in ((-0.42, "#e8e0d0 r0.3"), (0.0, "#8a2c22 r0.35"), (0.42, "#d8d2c2 r0.3")): # Trays, half full.
        out.append(b(0.36, 0.01, 0.3, x, 0.89, 0.08, c))
        for dx, dz, w, d in ((-0.175, 0, 0.012, 0.3), (0.175, 0, 0.012, 0.3), (0, -0.145, 0.36, 0.012), (0, 0.145, 0.36, 0.012)):
            out.append(b(w, 0.05, d, x + dx, 0.89, 0.08 + dz, c))
        out.append(b(0.34, 0.004, 0.28, x, 0.92, 0.08, "#4a3020 r0.02 a0.45"))
    out.append(b(2.4, 0.03, 0.18, 0, 1.22, -0.24, WOOD))
    for x in (-1.0, 0, 1.0):
        out.append(prism([[-0.08, 0.16], [0.08, 0.16], [-0.08, 0]], 0.025, x, 1.06, -0.23, WOOD, turn=[0, -90, 0]))
    glass = ("#5a3a1a r0.1 a0.75", "#3a5a4a r0.1 a0.65", "#2a3a5a r0.1 a0.7", "#c8d8d0 r0.05 a0.35")
    for i in range(15):
        x = -1.1 + i * 0.13
        if abs(x - 0.86) > 0.14:
            out.append(bottle(x, 1.25, -0.24 + 0.02 * (i % 2), 0.16 + 0.03 * (i % 3), 0.034, glass[i % 4]))
            out.append(b(0.045, 0.045, 0.002, x, 1.29, -0.205 + 0.02 * (i % 2), "#e0d2ae r0.9"))
    out += [b(0.24, 0.26, 0.02, 0.86, 1.25, -0.16, "#1c1714 r0.9")] # A slate for the count.
    # The red lamp on its bracket.
    out += [b(0.15, 0.2, 0.13, 0, 2.0, -0.18, IRON, r=0.01), b(0.11, 0.13, 0.01, 0, 2.03, -0.112, "#8a0a04 r0.4 g0.3"), cyl(0.05, 0.08, 0, 2.2, -0.18, IRON)]
    out += [lathe([[0, 0], [0.08, 0], [0.1, 0.14], [0.104, 0.15], [0.09, 0.15], [0.07, 0.01], [0, 0.01]], 0.92, 0.89, 0.05, "haunted_silver"), cyl(0.09, 0.32, -0.95, 0.29, 0.0, "#3a3028 r0.6"), cyl(0.12, 0.24, -0.6, 0.29, 0.02, "#6a4a2a r0.7"), *carton(0.3, 0.2, 0.3, 0.6, 0.29, 0)]
    return out


def camera():
    out = []
    top = 1.17
    for i in range(3): # A stand with three legs, one toward the sitter.
        a = math.radians(180 + i * 120)
        x, z = math.sin(a) * 0.46, math.cos(a) * 0.46
        out.append(tube([[x, 0, z], [x * 0.18, top - 0.02, z * 0.18]], 0.022, WOOD))
        out.append(sph(0.05, 0.03, 0.05, x, 0, z, BRASS, sides=10))
        out.append(tube([[x * 0.55, 0.46, z * 0.55], [0, 0.5, 0]], 0.008, BRASS))
    out += [cyl(0.2, 0.05, 0, top - 0.04, 0, BRASS), b(0.3, 0.03, 0.62, 0, top + 0.01, -0.08, WOOD, r=0.005)]
    out.append(b(0.4, 0.4, 0.05, 0, top + 0.03, 0.2, WOOD, r=0.006)) # The back, round the ground glass.
    out.append(b(0.34, 0.265, 0.01, 0, 1.2475, 0.222, "#0e0b09 r0.9"))
    for i in range(9): # Bellows.
        k = i / 8
        size = 0.36 - k * 0.12
        out.append(b(size, size, 0.022, 0, 1.38 - size / 2, 0.15 - k * 0.4, "#3a1a1c r0.85"))
        out.append(b(size - 0.03, size - 0.03, 0.028, 0, 1.38 - (size - 0.03) / 2, 0.128 - k * 0.4, "#2a1214 r0.9"))
    out.append(b(0.28, 0.28, 0.03, 0, 1.24, -0.3, WOOD, r=0.005))
    out += [cyl(0.13, 0.03, 0, 1.345, -0.33, BRASS, turn=[90, 0, 0]), cyl(0.11, 0.1, 0, 1.31, -0.38, BRASS, turn=[90, 0, 0])]
    for x in (-0.16, 0.16):
        out.append(cyl(0.03, 0.02, x, top + 0.04, -0.1, BRASS, turn=[0, 0, 90]))
    # The dark cloth, thrown back over the top.
    out += [b(0.44, 0.012, 0.36, 0, 1.6, 0.04, "haunted_velvet_black", r=0.005), b(0.012, 0.42, 0.34, -0.222, 1.2, 0.04, "haunted_velvet_black", r=0.005), b(0.44, 0.24, 0.012, 0, 1.38, -0.14, "haunted_velvet_black", r=0.005, turn=[-14, 0, 0])]
    out.append(hit(0.5, 1.5, 0.5, 0, 0, -0.05))
    return out


def sitter():
    out = [cyl(0.4, 0.03, 0, 0, -0.42, IRON), cyl(0.034, 1.2, 0, 0.03, -0.42, IRON), sph(0.07, 0.07, 0.07, 0, 1.17, -0.41, BRASS)]
    out += [hit(0.72, 0.46, 0.68, 0, 0, 0), hit(0.72, 1.0, 0.16, 0, 0, -0.3)]
    return out


def backdrop():
    out = []
    for x in (-1.56, 1.56):
        out += [b(0.07, 2.7, 0.09, x, 0, 0, WOOD), b(0.09, 0.05, 0.7, x, 0, 0.04, WOOD), b(0.05, 0.7, 0.05, x, 0.02, 0.2, WOOD, turn=[-26, 0, 0])]
    out += [b(3.3, 0.09, 0.24, 0, 2.66, -0.02, WOOD), hit(3.2, 2.6, 0.12, 0, 0, 0)]
    # A painted floorcloth runs from the canvas to under the chair.
    out += [b(2.7, 0.006, 2.3, 0, 0, 1.25, "#8a7c62 r0.95"), b(2.5, 0.008, 2.1, 0, 0, 1.25, "#a4957a r0.95")]
    for i in range(6):
        out += [b(2.5, 0.009, 0.012, 0, 0, 0.35 + i * 0.36, "#7a6c54 r0.95"), b(0.012, 0.009, 2.1, -1.05 + i * 0.42, 0, 1.25, "#7a6c54 r0.95")]
    return out


def cartes():
    out = [b(2.36, 0.05, 0.03, 0.02, 1.2, 0.012, WOOD), b(2.36, 0.05, 0.03, 0.02, 2.2, 0.012, WOOD), b(1.62, 0.98, 0.012, -0.35, 1.23, 0.006, "haunted_velvet_green")]
    x, y, w, h = 0.86, 1.72, 0.6, 0.72 # The big frame.
    for dx, dy, bw, bh in ((0, -h / 2, w, 0.06), (0, h / 2 - 0.06, w, 0.06), (-w / 2 + 0.03, -h / 2, 0.06, h), (w / 2 - 0.03, -h / 2, 0.06, h)):
        out.append(b(bw, bh, 0.04, x + dx, y + dy, 0.02, BRASS, r=0.012))
    out += [b(w - 0.06, h - 0.06, 0.01, x, y - h / 2 + 0.03, 0.015, "#e2d6ba r0.95"), b(0.2, 0.05, 0.006, x, y - 0.24, 0.024, BRASS)]
    return out


def console():
    out = table(1.5, 0.42, 0.8)
    out += [b(1.36, 0.02, 0.32, 0, 0.16, 0, WOOD)]
    for i in range(3): # Albums on the lower shelf.
        out.append(b(0.3 - i * 0.02, 0.06, 0.24, -0.4, 0.18 + i * 0.062, 0, ("#4a1f28 r0.7", "#1f3a34 r0.7", "#5a4424 r0.7")[i], r=0.006, turn=[0, i * 7, 0]))
    out += [b(0.12, 0.09, 0.09, 0.3 + i * 0.13, 0.18, 0, ("#2a2320 r0.8", "#5a2a24 r0.8")[i % 2], r=0.004) for i in range(3)]
    return out


def light_table():
    """The retouching desk: a slope of opal glass in a wooden frame, brushes and a loupe."""
    out = table(1.1, 0.62, 0.78)
    a = 20.05
    out += [b(0.5, 0.05, 0.56, 0, 0.85, 0.02, WOOD, turn=[a, 0, 0]), b(0.36, 0.055, 0.44, 0, 0.855, 0.02, "#fff0d0 r0.4 g0.7", turn=[a, 0, 0])]
    for x in (-0.23, 0.23):
        out.append(prism([[-0.26, 0], [0.26, 0], [0.26, 0.02], [-0.26, 0.2]], 0.03, x, 0.78, 0.02, WOOD, turn=[0, -90, 0]))
    out += [cyl(0.07, 0.11, 0.4, 0.78, -0.14, "#3a5a5a r0.3")] + [cyl(0.007, 0.2, 0.39 + 0.012 * i, 0.82, -0.14 + 0.01 * (i % 3), "#8a5a30 r0.6", turn=[6 - 4 * i, 0, 9 - 5 * i]) for i in range(5)]
    out += [cyl(0.05, 0.04, 0.4, 0.78, 0.1, BRASS), cyl(0.044, 0.004, 0.4, 0.821, 0.1, "#cfe0e6 r0.05 a0.5")]
    for i in range(6): # Plates waiting their turn, in a rack.
        out.append(b(0.17, 0.22, 0.004, -0.41, 0.79, -0.2 + i * 0.035, "#23282a r0.05 a0.8", turn=[-5, 0, 0]))
    out.append(b(0.2, 0.05, 0.26, -0.41, 0.78, -0.11, WOOD))
    return out


def desk():
    out = table(1.1, 0.6, 0.76)
    out += [b(1.0, 0.24, 0.16, 0, 0.76, -0.2, WOOD, r=0.006)] + [b(0.3, 0.09, 0.012, -0.33 + i * 0.33, 0.78 + 0.11 * j, -0.115, "haunted_boards") for i in range(3) for j in range(2)]
    out += [sph(0.018, 0.018, 0.018, -0.33 + i * 0.33, 0.815 + 0.11 * j, -0.1, BRASS, sides=8) for i in range(3) for j in range(2)]
    out += [lathe([[0, 0], [0.035, 0], [0.03, 0.04], [0.014, 0.05], [0.014, 0.06], [0, 0.06]], 0.42, 0.76, 0.05, "#1a2430 r0.05 a0.8"), tube([[0.42, 0.81, 0.05], [0.47, 0.96, 0.0]], 0.003, "#d8d0c0 r0.8")]
    out.append(b(0.5, 0.004, 0.36, 0, 0.76, 0.07, "#2f4a3a r0.95"))
    return out


def moon():
    """A paper moon to sit in."""
    r, q, dx, dy = 0.9, 0.7, 0.27, 0.27
    far = math.hypot(dx, dy)
    a = (far * far + r * r - q * q) / (2 * far) # Where the two circles cross.
    way, half = math.atan2(dy, dx), math.acos(a / r)
    back = math.atan2(r * math.sin(half), a - far)
    points = [[r * math.cos(t), 0.95 + r * math.sin(t)] for t in (way + half + (math.tau - 2 * half) * i / 40 for i in range(41))]
    points += [[dx + q * math.cos(t), 0.95 + dy + q * math.sin(t)] for t in (way - back - (math.tau - 2 * back) * i / 36 for i in range(1, 36))]
    low = min(p[1] for p in points)
    out = [prism([[x, y - low] for x, y in points], 0.12, 0, low, 0, "#d8cfae r0.8")]
    out += [cyl(0.1, 0.006, -0.46, 0.96, 0.064, "#3a3024 r0.9", turn=[90, 0, 0]), prism([[-0.16, 0], [0, 0.03], [0.02, 0.09], [-0.1, 0.05]], 0.008, -0.36, 0.66, 0.064, "#8a3a2c r0.9"), prism([[0, 0], [0.09, 0.03], [0.02, 0.2]], 0.05, -0.24, 0.82, 0.05, "#d0c6a2 r0.8")]
    out += [b(0.7, 0.05, 0.42, 0.1, 0.44, 0.16, WOOD, r=0.02), b(0.08, 0.44, 0.08, 0.38, 0, 0.3, WOOD), b(0.08, 0.44, 0.08, -0.18, 0, 0.3, WOOD), b(0.1, 1.9, 0.05, 0.1, 0, -0.12, WOOD), b(0.9, 0.05, 0.6, 0.1, 0, 0.05, WOOD)]
    for x, y in ((0.75, 1.75), (0.95, 1.35), (0.55, 2.05)): # Stars on wires.
        star = [[(0.07 if i % 2 == 0 else 0.03) * math.sin(math.pi * i / 5), 0.07 + (0.07 if i % 2 == 0 else 0.03) * math.cos(math.pi * i / 5)] for i in range(10)]
        out += [prism(star, 0.01, x, y, -0.05, "haunted_brass"), tube([[x, y + 0.07, -0.06], [0.1, 1.2, -0.12]], 0.003, IRON)]
    out += [hit(1.0, 0.46, 0.5, 0.1, 0, 0.1), hit(1.8, 1.8, 0.12, 0, 0, -0.04)]
    return out


def pedestal():
    return [lathe([[0, 0], [0.19, 0], [0.19, 0.05], [0.15, 0.08], [0.12, 0.12], [0.11, 0.7], [0.13, 0.74], [0.17, 0.8], [0.18, 0.84], [0, 0.84]], 0, 0, 0, "#b8b0a0 r0.8", solid=True)] + [b(0.2, 0.05, 0.15, 0, 0.84, 0, "#4a1f28 r0.7", r=0.005, turn=[0, 20, 0]), b(0.17, 0.035, 0.12, 0.01, 0.89, 0, "#24302c r0.7", r=0.004, turn=[0, -10, 0])]


def reflector():
    return [cyl(0.03, 1.05, 0, 0, 0, WOOD), b(0.7, 0.05, 0.06, 0, 0, 0, WOOD), b(0.06, 0.05, 0.6, 0, 0, 0, WOOD), b(1.0, 1.1, 0.02, 0, 1.0, 0.06, "#e8e2d2 r0.95", turn=[-12, 0, 0]), hit(0.8, 1.9, 0.2, 0, 0, 0)] + [b(1.04, 0.03, 0.04, 0, y, z, WOOD) for y, z in ((0.99, 0.17), (2.05, -0.05))]


def shelf():
    return [b(1.0, 0.03, 0.26, 0, 0.9, 0.13, WOOD)] + [prism([[0, 0.2], [0.2, 0.2], [0, 0]], 0.03, x, 0.7, 0, WOOD, turn=[0, -90, 0]) for x in (-0.4, 0.4)] + [bottle(0.38, 0.93, 0.12, 0.2, 0.04, "#5a3a1a r0.1 a0.75"), hit(1.0, 0.95, 0.24, 0, 0, 0.13)]


PROPS = {
    K + "shell": prop(shell()),
    K + "darkroom": prop(darkroom(), script="haunted/attic/darkroom"),
    K + "camera": prop(camera(), script="haunted/attic/plate_camera"),
    K + "plates": prop([b(0.26, 0.02, 0.24, 0, 0, 0, WOOD)] + [b(0.26, 0.17, 0.014, 0, 0, z, WOOD) for z in (-0.12, 0.12)] + [b(0.014, 0.17, 0.24, x, 0, 0, WOOD) for x in (-0.125, 0.125)], script="haunted/attic/plate_box"),
    K + "sitter": prop(sitter(), [model("ArmChair_01", 0, 0, 0, 0, 0.94)], script="haunted/attic/clamp", seats=[{"at": [0, 0.46, 0.03], "size": [0.72, 1.0, 0.7]}]),
    K + "backdrop": prop(backdrop(), script="haunted/attic/backdrop"),
    K + "cartes": prop(cartes(), script="haunted/attic/cartes"),
    K + "console": prop(bound(console())),
    K + "box_camera": prop([], script="haunted/attic/box_camera"),
    K + "light_table": prop(light_table(), script="haunted/attic/retouch"),
    K + "desk": prop(desk()),
    K + "walter": prop([lathe([[0, 0], [0.22, 0], [0.22, 0.03], [0.02, 0.07], [0.02, 1.4], [0, 1.4]], 0, 0, 0, WOOD), hit(0.46, 1.5, 0.4, 0, 0, 0)], script="haunted/attic/walter"),
    K + "moon": prop(moon(), seats=[{"at": [0.1, 0.5, 0.16], "size": [0.9, 1.1, 0.6]}]),
    K + "pedestal": prop(bound(pedestal())),
    K + "reflector": prop(reflector()),
    K + "shelf": prop(shelf()),
    K + "chair": prop(ladder_back() + [hit(0.46, 0.46, 0.44, 0, 0, 0)], seats=[{"at": [0, 0.46, 0.04], "size": [0.5, 0.95, 0.56]}]),
}


def P3(*a, **k):
    return on(ATTIC, P(*a, **k))[0]


PLACED = [
    P3("attic_studio_shell", K + "shell", 0, 0),
    P3("attic_studio_darkroom", K + "darkroom", -17.5, 1.72),
    P3("attic_studio_dark_card", "document", -15.75, 1.4, 0, y=1.55, text="haunted_attic/darkroom", standing=True, fixed=True),
    P3("attic_studio_camera", K + "camera", -16.75, 10.9, -90, chair=[0.0, -2.75]),
    P3("attic_studio_sitter", K + "sitter", -14.0, 10.9, -90),
    P3("attic_studio_backdrop", K + "backdrop", -12.42, 10.9, -90),
    P3("attic_studio_pedestal", K + "pedestal", -13.3, 9.85),
    P3("attic_studio_reflector", K + "reflector", -14.9, 12.75, 215),
    P3("attic_studio_cartes", K + "cartes", -12.085, 7.65, -90),
    P3("attic_studio_console", K + "console", -12.36, 7.35, -90),
    P3("attic_studio_box_camera", K + "box_camera", -12.36, 7.75, -60, y=0.8),
    P3("attic_studio_prices", "document", -12.09, 3.98, -90, y=1.6, text="haunted_attic/prices", standing=True, fixed=True),
    P3("attic_studio_shelf", K + "shelf", -17.6, 3.68),
    P3("attic_studio_plates", K + "plates", -17.75, 3.82, y=0.93),
    P3("attic_studio_method", "document", -17.75, 3.69, 0, y=1.6, text="haunted_attic/method", standing=True, fixed=True),
    P3("attic_studio_lantern", "haunted_house_lantern", -16.75, 3.69, 0, y=1.5),
    P3("attic_studio_light_table", K + "light_table", -19.5, 5.0, 90),
    P3("attic_studio_stool", "haunted_attic_stool", -18.75, 5.0),
    P3("attic_studio_desk", K + "desk", -19.0, 7.9, 90),
    P3("attic_studio_confession", "document", -18.9, 7.95, 84, y=0.768, text="haunted_attic/confession"),
    P3("attic_studio_desk_candle", "haunted_house_candle", -19.05, 7.5, y=0.76),
    P3("attic_studio_desk_chair", K + "chair", -18.1, 8.0, -80),
    P3("attic_studio_walter", K + "walter", -19.0, 13.9, 135),
    P3("attic_studio_moon", K + "moon", -13.5, 13.9, 200),
    P3("attic_studio_rug", "haunted_attic_rug", -16.3, 7.2),
    P3("attic_studio_lamp", "haunted_attic_lamp", -15.6, 8.2, y=3.3, drop=1.1, sort="oil", shines=True, energy=1.0),
    P3("attic_studio_lamp_window", "haunted_attic_lamp", -18.2, 12.2, y=3.3, drop=1.05, sort="oil"),
    P3("attic_studio_dust", "haunted_attic_dust", -16, 12.5, y=1.7, size=[4, 2.4, 4]),
    P3("attic_studio_web_1", "haunted_attic_web", -19.82, 14.8, 0, y=2.27),
    P3("attic_studio_web_2", "haunted_attic_web", -12.12, 14.8, 180, y=2.27),
]
GLOW = "#ffb469"
LIGHTS = on(ATTIC,
    Lt("attic_studio_light", -15.6, 8.2, 2.1, e=0.74, r=6.5, c=GLOW, panel=False), Lt("attic_studio_light_window", -18.2, 12.2, 2.15, e=0.54, r=5.0, c=GLOW, panel=False),
    Lt("attic_studio_light_door", -13.6, 5.0, 2.5, e=0.47, r=4.5, c=GLOW, panel=False), Lt("attic_studio_light_red", -17.5, 2.3, 2.0, e=0.54, r=3.0, c="#ff4a30", panel=False),
    Lt("attic_studio_light_desk", -18.9, 7.5, 1.1, e=0.27, r=2.6, c=GLOW, panel=False),
)
VIEWS = [{"name": "haunted_attic_studio", "level": 68, "at": [-18.6, 1.65, 9.6], "yaw": -110, "pitch": -5},
    {"name": "haunted_attic_studio_door", "level": 68, "at": [-13.0, 1.65, 6.0], "yaw": 100, "pitch": -5},
    {"name": "haunted_attic_studio_darkroom", "level": 68, "at": [-15.6, 1.65, 3.0], "yaw": 60, "pitch": -12}]
