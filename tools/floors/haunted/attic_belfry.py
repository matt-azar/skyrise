"""The belfry: six bells to ring, bats, pigeons, the clock behind the rose window, the vane and the lightning rod."""
import math

from floor_kit import *
from haunted._attic_parts import *

ATTIC = 3
K = "haunted_attic_belfry_"


def timber():
    out = []
    for x in (-10.4, -4.4, -1.6, 1.6, 6.0, 10.0):
        out.append(beam(x, 9.08, x, 14.85, 3.38, 0.18, 0.22))
        for z, lean in ((9.14, -45), (14.8, 45)): # Knee braces.
            out.append(b(0.1, 0.1, 0.9, x, 3.02, z + (0.28 if lean < 0 else -0.28), WOOD, turn=[lean, 0, 0]))
    out.append(beam(-11.92, 12, 11.92, 12, 3.42, 0.14, 0.18))
    # The bell frame on four posts.
    for x in (-9.0, -5.8):
        for z in (10.4, 13.6):
            out.append(s(0.17, 3.6, 0.17, x, 0, z, WOOD))
        out.append(beam(x, 10.4, x, 13.6, 3.2, 0.16, 0.2))
    for z in (10.4, 13.6):
        out.append(beam(-9.0, z, -5.8, z, 3.2, 0.16, 0.2))
    for i in range(6): # A bearer for each bell.
        a = math.tau * i / 6 + math.pi / 6
        x, z = -7.4 + math.sin(a) * 1.17, 12.0 + math.cos(a) * 1.17
        out += [b(0.62, 0.07, 0.09, x, 3.2, z, WOOD, turn=[0, math.degrees(a), 0]), b(0.05, 0.4, 0.05, x, 3.2, z, IRON)]
    # Tracery makes the tall window a round one.
    r, w, h = 1.25, 1.34, 1.46
    for sx in (-1, 1):
        for sy in (-1, 1):
            curve = [[r * math.cos(math.radians(90 * i / 14)), r * math.sin(math.radians(90 * i / 14))] for i in range(15)]
            pts = [[sx * p[0], sy * p[1]] for p in curve] + [[0, sy * h], [sx * w, sy * h], [sx * w, 0]]
            low = min(p[1] for p in pts)
            out.append(prism([[p[0], p[1] - low] for p in pts], 0.07, 0, 1.82 + low, 14.8, WOOD))
    ring = [[1.27 * math.cos(math.tau * i / 40), 1.27 + 1.27 * math.sin(math.tau * i / 40), 0] for i in range(41)]
    out.append(tube(ring, 0.05, WOOD, 0, 0.55, 14.76))
    out += [b(3.0, 0.1, 0.3, 0, 0.3, 14.72, WOOD, r=0.02)]
    return out


def works():
    """The iron frame of the tower clock, to one side of the window. The origin is under the dial."""
    cx, cz = 2.55, -0.85
    out = []
    for x in (-0.52, 0.52):
        for z in (-0.3, 0.12):
            out.append(tube([[cx + x * 1.15, 0, cz + z * 1.2], [cx + x, 0.6, cz + z], [cx + x, 1.5, cz + z]], 0.026, IRON))
            out.append(sph(0.07, 0.07, 0.07, cx + x, 1.48, cz + z, BRASS, sides=12))
    for y in (0.6, 1.46):
        for z in (-0.3, 0.12):
            out.append(b(1.08, 0.05, 0.035, cx, y, cz + z, IRON))
        for x in (-0.52, 0.52):
            out.append(b(0.035, 0.05, 0.42, cx + x, y, cz - 0.09, IRON))
    out += [b(1.3, 0.12, 0.8, cx, 0, cz - 0.09, WOOD), b(0.3, 0.1, 0.01, cx, 1.36, cz - 0.325, BRASS), hit(1.2, 1.5, 0.6, cx, 0, cz - 0.09)]
    for x, y in ((-0.3, 0.16), (0.3, 0.3)): # Weights on their lines.
        out += [cyl(0.16, 0.3, cx + x, y, cz - 0.18, IRON), cyl(0.006, 0.6, cx + x, y + 0.3, cz - 0.18, "#a08a5e r0.95")]
    return out


def pew():
    out = [s(1.9, 0.05, 0.42, 0, 0.42, 0, WOOD, r=0.01), b(1.9, 0.5, 0.04, 0, 0.5, -0.22, WOOD, turn=[-7, 0, 0]), b(1.96, 0.05, 0.07, 0, 0.98, -0.26, WOOD, r=0.02), hit(1.9, 0.95, 0.08, 0, 0, -0.24), b(1.8, 0.05, 0.36, 0, 0.47, 0.01, "haunted_velvet_plum", r=0.02)]
    end = [[-0.27, 0], [0.24, 0], [0.24, 0.38], [0.2, 0.46], [0.22, 0.62], [0.14, 0.68], [-0.12, 0.7], [-0.17, 0.9], [-0.24, 1.08], [-0.31, 1.0], [-0.3, 0.6]]
    for x in (-0.95, 0.95):
        out.append(prism(end, 0.05, x, 0, 0, WOOD, turn=[0, -90, 0]))
    return out


def scope():
    out = []
    for i in range(3):
        a = math.radians(60 + i * 120)
        x, z = math.sin(a) * 0.4, math.cos(a) * 0.4
        out += [tube([[x, 0, z], [x * 0.12, 1.32, z * 0.12]], 0.018, WOOD), sph(0.04, 0.03, 0.04, x, 0, z, BRASS, sides=8), tube([[x * 0.6, 0.5, z * 0.6], [0, 0.52, 0]], 0.006, BRASS)]
    out += [cyl(0.13, 0.05, 0, 1.3, 0, BRASS), cyl(0.05, 0.1, 0, 1.34, 0, BRASS), hit(0.4, 1.4, 0.4, 0, 0, 0)]
    return out


def loft():
    """Nest boxes: two rows of three, with straw, a perch board, and a bin of grain."""
    out = [b(1.5, 1.62, 0.02, 0, 0.9, -0.2, BOARDS)]
    for y in (0.9, 1.34, 1.78, 2.22, 2.5):
        out.append(b(1.5, 0.025, 0.5 if y < 2.4 else 0.6, 0, y, 0.02, BOARDS))
    for x in (-0.75, -0.25, 0.25, 0.75):
        out.append(b(0.025, 1.6, 0.42, x, 0.92, 0, BOARDS))
    for x in (-0.7, 0.7):
        out.append(b(0.06, 0.9, 0.06, x, 0, 0.1, WOOD))
    for row in range(3):
        for column in range(3):
            x, y = -0.5 + column * 0.5, 0.925 + row * 0.44
            out.append(sph(0.4, 0.09, 0.34, x, y - 0.02, 0.0, "#a08a50 r1", sides=12))
            for i in range(5):
                out.append(tube([[x - 0.18, y + 0.03, 0.05 * i - 0.05], [x, y + 0.06, 0.08], [x + 0.17, y + 0.02, 0.16 - 0.04 * i]], 0.003, "#b8a060 r1", sides=4))
    out += [cyl(0.34, 0.5, 0.95 - 0.09, 0, 0.34, "#6a5a48 r0.9"), cyl(0.36, 0.03, 0.86, 0.16, 0.34, IRON), cyl(0.36, 0.03, 0.86, 0.4, 0.34, IRON), sph(0.3, 0.1, 0.3, 0.86, 0.45, 0.34, "#c8a050 r0.9", sides=14)]
    out += [hit(1.5, 2.5, 0.5, 0, 0, 0), hit(0.34, 0.5, 0.34, 0.86, 0, 0.34)]
    return out


def vane():
    out = [lathe([[0, 0], [0.26, 0], [0.24, 0.05], [0.1, 0.1], [0.07, 0.3], [0.12, 0.42], [0.08, 0.55], [0.16, 0.7], [0.2, 0.72]], 0, 0, 0, WOOD), cyl(0.9, 0.05, 0, 0.72, 0, WOOD, solid=True), cyl(0.82, 0.012, 0, 0.765, 0, "#d8c8a0 r0.9")]
    out.append(hit(0.6, 0.75, 0.6, 0, 0, 0))
    for i in range(16):
        a = math.tau * i / 16
        q = 0.28 if i % 4 == 0 else (0.22 if i % 2 == 0 else 0.14)
        out.append(prism([[-0.03, 0], [0, q], [0.03, 0]], 0.003, math.sin(a) * (0.08 + q / 2), 0.778 - q / 2, -math.cos(a) * (0.08 + q / 2), "#6a2430 r0.8" if i % 4 == 0 else "#2f3f3a r0.8", turn=[-90, math.degrees(-a), 0]))
    out += [b(0.5, 0.18, 0.012, 0, 0.52, 0.425, "#1c1512 r0.5"), b(0.54, 0.22, 0.01, 0, 0.5, 0.418, BRASS, r=0.004)]
    out += [b(0.03, 0.2, 0.3, x, 0.52, 0.28, WOOD) for x in (-0.22, 0.22)]
    return out


def influence():
    out = [s(0.95, 0.05, 0.5, 0, 0.78, 0, WOOD, r=0.01), hit(0.95, 0.8, 0.5, 0, 0, 0)]
    for x in (-0.42, 0.42):
        for z in (-0.19, 0.19):
            out += leg(x, z, 0.78, 0.028)
    for z in (-0.09, 0.09):
        out += [b(0.05, 0.5, 0.03, 0, 0.83, z, WOOD), b(0.24, 0.04, 0.03, 0, 0.83, z, WOOD)]
    for x in (-0.33, 0.33): # Leyden jars.
        out += [cyl(0.13, 0.2, x, 0.83, 0, "#b8c8c0 r0.05 a0.35"), cyl(0.133, 0.12, x, 0.83, 0, "haunted_silver"), cyl(0.12, 0.015, x, 1.03, 0, WOOD), cyl(0.01, 0.14, x, 1.04, 0, BRASS), sph(0.035, 0.035, 0.035, x, 1.17, 0, BRASS, sides=12)]
    out += [tube([[-0.33, 1.19, 0], [-0.4, 1.24, 0.03], [-0.44, 1.32, 0.06]], 0.007, BRASS), sph(0.07, 0.07, 0.07, -0.44, 1.285, 0.06, BRASS, sides=16)]
    out += [tube([[0.33, 1.19, 0], [0.45, 1.28, -0.03], [0.62, 1.3, -0.06]], 0.007, BRASS), cyl(0.024, 2.35, 0.62, 1.25, -0.06, IRON), b(0.12, 0.04, 0.12, 0.62, 3.5, -0.06, BRASS)]
    for y in (1.44, 2.04, 2.64):
        out += [cyl(0.06, 0.03, 0.62, y, -0.06, BRASS), cyl(0.06, 0.03, 0.62, y + 0.17, -0.06, BRASS)]
    out += [tube([[0, 1.16, 0.12], [0, 1.16, 0.2], [0.12, 1.06, 0.21]], 0.009, IRON), cyl(0.03, 0.09, 0.12, 1.02, 0.24, WOOD, turn=[90, 0, 0])]
    return out


def spare_bell():
    """A cracked bell on blocks."""
    q = [[0.34, 0], [0.33, 0.03], [0.26, 0.2], [0.21, 0.42], [0.18, 0.56], [0.1, 0.63], [0, 0.64]]
    return [b(0.8, 0.12, 0.16, 0, 0, z, WOOD, solid=True) for z in (-0.2, 0.2)] + [lathe(q, 0, 0.12, 0, "#5a4c2c r0.55 m0.8"), hit(0.6, 0.7, 0.6, 0, 0.1, 0), prism([[-0.006, 0], [0.012, 0], [0.004, 0.2], [0.016, 0.34], [-0.004, 0.2]], 0.02, 0, 0.13, 0.32, "#0c0a08 r1", turn=[-18, 0, 0])]


PROPS = {
    K + "timber": prop(timber()),
    K + "bells": prop([], script="haunted/attic/bells"),
    K + "bats": prop([], script="haunted/attic/bats"),
    K + "clock": prop(works(), script="haunted/attic/clock"),
    K + "pew": prop(pew(), seats=[{"at": [x, 0.5, 0.02], "size": [0.58, 0.95, 0.5]} for x in (-0.62, 0, 0.62)]),
    K + "telescope": prop(scope(), script="haunted/attic/telescope"),
    K + "pigeons": prop(loft(), script="haunted/attic/pigeons"),
    K + "vane": prop(vane(), script="haunted/attic/vane"),
    K + "influence": prop(influence(), script="haunted/attic/influence"),
    K + "spare": prop(spare_bell()),
    K + "droppings": prop([cyl(0.05 + 0.03 * (i % 3), 0.003, math.sin(i * 2.4) * 0.16 * math.sqrt(i), 0, math.cos(i * 2.4) * 0.09 * math.sqrt(i), "#b8b4a4 r1") for i in range(22)]),
}


def P3(*a, **k):
    return on(ATTIC, P(*a, **k))[0]


PLACED = [
    P3("attic_belfry_timber", K + "timber", 0, 0),
    P3("attic_belfry_bells", K + "bells", -7.4, 12.0),
    P3("attic_belfry_rules", "document", -11.9, 12.0, 90, y=1.6, text="haunted_attic/rules", standing=True, fixed=True),
    P3("attic_belfry_bats", K + "bats", 2.5, 12.0, y=3.4, out_at=[5.5, -1.4, 2.7], beams=[[-0.9, -1.6], [-0.9, 1.2], [3.5, -1.4], [3.5, 1.3]]),
    P3("attic_belfry_clock", K + "clock", 0, 14.72),
    P3("attic_belfry_pew", K + "pew", -0.4, 12.6),
    P3("attic_belfry_telescope", K + "telescope", 8.0, 14.0),
    P3("attic_belfry_pigeons", K + "pigeons", 11.55, 11.8, -90),
    P3("attic_belfry_floor", K + "droppings", 10.6, 11.8, 90),
    P3("attic_belfry_vane", K + "vane", 4.6, 11.4),
    P3("attic_belfry_influence", K + "influence", 7.4, 9.42),
    P3("attic_belfry_spare", K + "spare", -3.4, 14.1, 30),
    P3("attic_belfry_boxes", "haunted_attic_box", -11.4, 9.6, 12),
    P3("attic_belfry_boxes_top", "haunted_attic_box_small", -11.38, 9.6, -10, y=0.36),
    P3("attic_belfry_boxes_b", "haunted_attic_box", -4.6, 9.45, -6),
    P3("attic_belfry_crates", "haunted_attic_stack_crates", 11.2, 14.2, 180),
    P3("attic_belfry_lamp_bells", "haunted_attic_lamp", -3.7, 11.6, y=3.6, drop=1.4, sort="oil", shines=True, energy=0.9),
    P3("attic_belfry_lamp_vane", "haunted_attic_lamp", 3.2, 12.6, y=3.6, drop=1.4, sort="oil", shines=True, energy=0.9),
    P3("attic_belfry_lamp_door", "haunted_attic_lamp", 9.6, 10.4, y=3.6, drop=1.4, sort="oil"),
    P3("attic_belfry_dust", "haunted_attic_dust", 0, 12.6, y=1.8, size=[7, 2.4, 3.5]),
    P3("attic_belfry_web_1", "haunted_attic_web", -11.86, 14.78, 0, y=2.55),
    P3("attic_belfry_web_2", "haunted_attic_web", 11.86, 14.78, 180, y=2.55),
    P3("attic_belfry_web_3", "haunted_attic_web", -11.86, 9.14, 0, y=2.55),
]
GLOW = "#ffb469"
LIGHTS = on(ATTIC,
    Lt("attic_belfry_light_bells", -3.7, 11.6, 2.2, e=0.68, r=6.5, c=GLOW, panel=False), Lt("attic_belfry_light_vane", 3.2, 12.6, 2.2, e=0.61, r=6.0, c=GLOW, panel=False),
    Lt("attic_belfry_light_door", 9.6, 10.4, 2.2, e=0.54, r=5.0, c=GLOW, panel=False), Lt("attic_belfry_light_west", -9.6, 10.6, 2.4, e=0.41, r=4.5, c=GLOW, panel=False),
)
VIEWS = [{"name": "haunted_attic_belfry_rose", "level": 68, "at": [-0.6, 1.65, 9.6], "yaw": 180, "pitch": 2},
    {"name": "haunted_attic_belfry_bells", "level": 68, "at": [-3.6, 1.65, 10.4], "yaw": 112, "pitch": 6},
    {"name": "haunted_attic_belfry_east", "level": 68, "at": [2.2, 1.65, 9.8], "yaw": -112, "pitch": -2}]
