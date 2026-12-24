"""The paper theater in the attic: a clockwork stage and its desk, marionettes, a fortune-teller and a shadow sheet."""
import math

from floor_kit import *
from haunted._attic_parts import *

ATTIC = 3
K = "haunted_attic_theater_"
PLUM, GILT = "haunted_velvet_plum", "haunted_brass"


def shell():
    out = slope("east", 19.85, 5.7, 11.9, 3.3)
    for z in (2.8, 5.4, 8.0, 10.6):
        out.append(beam(12.08, z, 19.85, z, 3.1))
    for z in (2.2, 7.2, 10.4):
        out.append(b(0.07, 3.3, 0.1, 12.11, 0, z, WOOD))
    for x in (12.9, 14.6, 16.9, 19.5):
        out.append(b(0.1, 3.3, 0.07, x, 0, 1.41, WOOD))
    return out


def stage():
    """The front wall with its opening, the stage behind it, and the prompt desk. It faces +Z."""
    red, dark = "#4a1822 r0.7", "#2a1410 r0.6"
    w0, w1 = -3.87, 3.87
    out = [s(w1 - w0, 1.0, 0.1, 0, 0, -0.05, red), s(-1.36 - w0, 2.3, 0.1, (w0 - 1.36) / 2, 1.0, -0.05, red), s(w1 - 1.36, 2.3, 0.1, (w1 + 1.36) / 2, 1.0, -0.05, red), s(2.72, 0.8, 0.1, 0, 2.5, -0.05, red)]
    out += [b(2.9, 0.04, 1.0, 0, 0.98, -0.5, BOARDS), b(3.0, 1.9, 0.03, 0, 0.98, -1.0, "#1c2434 r1")]
    for x in (-1.5, 1.5):
        out.append(b(0.03, 1.9, 1.0, x, 0.98, -0.5, "#14100f r1"))
    out.append(b(3.0, 0.03, 1.0, 0, 2.86, -0.5, "#14100f r1"))
    # Gilt round the opening: columns, a frieze with swags, and a moth over a lily.
    for x in (-1.5, 1.5):
        out += [lathe([[0, 0], [0.12, 0], [0.12, 0.06], [0.085, 0.1], [0.07, 0.14], [0.062, 1.3], [0.085, 1.36], [0.11, 1.42], [0.12, 1.5], [0, 1.5]], x, 1.0, 0.03, GILT, sides=20)]
        out += [b(0.3, 0.9, 0.06, x, 0.06, 0.02, dark), b(0.2, 0.7, 0.02, x, 0.16, 0.055, red), b(0.24, 0.74, 0.012, x, 0.14, 0.052, GILT)]
        out.append(sph(0.13, 0.13, 0.13, x, 2.88, 0.05, GILT))
    out += [b(3.4, 0.08, 0.14, 0, 0.94, 0.05, GILT, r=0.02), b(3.4, 0.06, 0.16, 0, 2.5, 0.03, GILT, r=0.02), b(3.4, 0.06, 0.18, 0, 2.8, 0.03, GILT, r=0.02), b(3.1, 0.24, 0.03, 0, 2.56, 0.035, dark), b(7.7, 0.1, 0.12, 0, 0, 0.02, dark), b(7.7, 0.08, 0.09, 0, 3.2, 0.02, GILT)]
    for i in range(5): # Panels below the stage.
        x = -1.08 + i * 0.54
        out += [b(0.44, 0.66, 0.012, x, 0.18, 0.006, GILT), b(0.4, 0.62, 0.016, x, 0.2, 0.008, dark)]
    for i in range(7): # A pelmet of scallops.
        x = -1.2 + i * 0.4
        out.append(prism([[x0, y0] for x0, y0 in [[-0.21, 0.22], [0.21, 0.22]] + [[0.21 * math.cos(math.pi * k / 10), 0.1 - 0.1 * math.sin(math.pi * k / 10)] for k in range(11)]], 0.03, x, 2.29, 0.035, PLUM))
        out.append(cyl(0.02, 0.06, x, 2.24, 0.035, GILT))
    m = [[0, 0.02], [0.05, 0.06], [0.2, 0.02], [0.16, 0.12], [0.3, 0.26], [0.1, 0.22], [0.03, 0.18]]
    out.append(prism(m + [[-x, y] for x, y in reversed(m[1:])], 0.03, 0, 2.86, 0.06, GILT))
    # Painted panels on the wings of the wall.
    for x, w in ((-2.8, 1.3), (2.8, 1.3)):
        out += [b(w, 1.5, 0.012, x, 1.28, 0.006, GILT), b(w - 0.06, 1.44, 0.016, x, 1.31, 0.008, dark), b(w - 0.2, 1.3, 0.018, x, 1.38, 0.01, "#1f2f38 r0.8")]
        for i in range(3): # Lilies.
            lx = x - 0.3 + i * 0.3
            h = 0.5 + 0.2 * (i % 2)
            out += [tube([[lx, 1.44, 0.024], [lx + 0.03, 1.44 + h * 0.6, 0.026], [lx, 1.44 + h, 0.026]], 0.008, "#4a6a4a r0.9"), prism([[0, 0], [0.09, 0.12], [0.05, 0.14], [0, 0.2], [-0.05, 0.14], [-0.09, 0.12]], 0.008, lx, 1.42 + h, 0.026, "#d8d0bc r0.9")]
    # The crank's plate, and the prompt desk.
    out += [cyl(0.3, 0.02, -1.95, 0.85, 0.02, BRASS, turn=[90, 0, 0])]
    out += [s(1.15, 0.86, 0.5, 2.82, 0, 0.58, WOOD, r=0.01), b(1.2, 0.04, 0.56, 2.82, 0.95, 0.58, WOOD, r=0.01), b(1.15, 0.1, 0.5, 2.82, 0.86, 0.58, WOOD), b(0.95, 0.6, 0.02, 2.82, 0.14, 0.835, dark), b(1.04, 0.05, 0.016, 2.82, 0.905, 0.836, BRASS)]
    out += [b(0.12, 0.012, 0.03, 2.42 + i * 0.2, 0.985, 0.62, IRON) for i in range(5)]
    return out


def bench():
    out = [s(3.0, 0.06, 0.36, 0, 0.4, 0, WOOD, r=0.015), b(2.9, 0.04, 0.32, 0, 0.46, 0, "#5a1f2a r0.95", r=0.018), hit(3.0, 0.42, 0.3, 0, 0, 0)]
    side = [[-0.19, 0], [-0.12, 0], [-0.06, 0.12], [0.06, 0.12], [0.12, 0], [0.19, 0], [0.16, 0.4], [-0.16, 0.4]]
    out += [prism(side, 0.045, x, 0, 0, WOOD, turn=[0, 90, 0]) for x in (-1.35, 0, 1.35)] + [b(2.7, 0.07, 0.03, 0, 0.22, 0, WOOD)]
    return out


def case():
    """The fortune-teller's cabinet: glass on three sides, a painted hood, a slot and a saucer."""
    red, h = "#5a1c26 r0.6", 0.72
    out = [s(0.94, h, 0.66, 0, 0, 0, WOOD, r=0.01), b(1.0, 0.05, 0.72, 0, h, 0, WOOD, r=0.015), b(1.0, 0.08, 0.72, 0, 0, 0, WOOD, r=0.015)]
    out += [b(0.7, 0.44, 0.012, 0, 0.16, 0.334, BRASS), b(0.66, 0.4, 0.016, 0, 0.18, 0.334, red)]
    for x in (-0.445, 0.445):
        for z in (-0.3, 0.3):
            out.append(b(0.04, 1.16, 0.04, x, 0.77, z, WOOD))
    out += [b(0.86, 1.16, 0.004, 0, 0.77, 0.3, "#cfe0e0 r0.03 a0.08")] + [b(0.004, 1.16, 0.58, x, 0.77, 0, "#cfe0e0 r0.03 a0.08") for x in (-0.445, 0.445)]
    out += [b(0.88, 1.16, 0.02, 0, 0.77, -0.3, "haunted_velvet_green"), b(1.0, 0.26, 0.72, 0, 1.93 + 0.05, 0, WOOD, r=0.02), b(0.88, 0.17, 0.02, 0, 2.02, 0.36, red), b(0.98, 0.05, 0.7, 0, 1.92, 0, BRASS, r=0.01)]
    out.append(prism([[-0.5, 0], [0.5, 0], [0.36, 0.1], [0.14, 0.14], [0, 0.26], [-0.14, 0.14], [-0.36, 0.1]], 0.06, 0, 2.24, 0.3, WOOD))
    out += [cyl(0.14, 0.02, 0, 2.29, 0.335, BRASS, turn=[90, 0, 0]), b(0.84, 0.02, 0.52, 0, 0.94, 0, "#2f1f3a r0.95")]
    out += [b(0.18, 0.035, 0.012, -0.24, 0.768, 0.36, BRASS), lathe([[0, 0], [0.03, 0], [0.07, 0.015], [0.075, 0.02], [0, 0.012]], 0.52 - 0.1, 0.77, 0.33, BRASS), hit(1.0, 2.2, 0.72, 0, 0, 0)]
    return out


def rack():
    out = [b(3.3, 0.09, 0.05, 0, 2.38, 0.03, WOOD), b(3.3, 0.05, 0.02, 0, 0.98, 0.012, WOOD)]
    for i in range(5):
        x = (i - 2) * 0.62
        out.append(tube([[x, 2.42, 0.05], [x, 2.44, 0.16], [x, 2.4, 0.2], [x, 2.365, 0.19]], 0.007, IRON))
        out += [b(0.5, 1.32, 0.01, x, 1.02, 0.006, "#3a2a34 r0.95"), b(0.2, 0.05, 0.01, x, 1.0, 0.02, BRASS)]
    return out


def frame():
    out = []
    for x in (-0.86, 0.86):
        out += [b(0.08, 2.15, 0.07, x, 0, 0, WOOD), b(0.09, 0.06, 0.6, x, 0, 0, WOOD)]
    out += [b(1.8, 0.08, 0.07, 0, 2.07, 0, WOOD), b(1.8, 0.08, 0.07, 0, 0.87, 0, WOOD), b(1.64, 1.12, 0.01, 0, 0.94, -0.012, "#3a2c20 r1"), b(1.64, 0.85, 0.02, 0, 0.04, 0, "haunted_velvet_black"), hit(1.8, 2.1, 0.16, 0, 0, 0)]
    out.append(prism([[-0.4, 0], [0.4, 0], [0.2, 0.08], [0, 0.18], [-0.2, 0.08]], 0.04, 0, 2.15, 0, WOOD))
    return out


def workbench():
    """Where the puppets are made: a table of heads, limbs and pots of paint."""
    out = table(1.5, 0.6, 0.82)
    skin = "#d8b48c r0.6"
    for i in range(4): # Heads on pegs, not all finished.
        x = -0.55 + i * 0.19
        out += [cyl(0.05, 0.02, x, 0.82, -0.12, WOOD), cyl(0.014, 0.12, x, 0.84, -0.12, WOOD), sph(0.1, 0.13, 0.11, x, 0.94, -0.12, skin if i != 2 else "#b89068 r0.8")]
        if i < 2:
            out += [sph(0.014, 0.014, 0.014, x + d, 1.01, -0.07, "#141010 r0.1", sides=8) for d in (-0.02, 0.02)]
    for i in range(7): # Arms and legs.
        out.append(tube([[0.1 + i * 0.05, 0.835, 0.02], [0.13 + i * 0.05, 0.835, 0.13], [0.1 + i * 0.05, 0.835, 0.22]], 0.011, skin))
    for i, c in enumerate(("#a02a2a", "#2a4a7a", "#d8b040", "#e8e0d0", "#1c1c1e")):
        out += [cyl(0.055, 0.05, 0.34 + (i % 3) * 0.08, 0.82, -0.2 + (i // 3) * 0.08, "#b8a888 r0.7"), cyl(0.046, 0.004, 0.34 + (i % 3) * 0.08, 0.868, -0.2 + (i // 3) * 0.08, c + " r0.4")]
    out += [b(0.24, 0.05, 0.2, -0.45, 0.82, 0.12, WOOD)] + [sph(0.022, 0.022, 0.022, -0.53 + (i % 5) * 0.04, 0.86, 0.06 + (i // 5) * 0.04, ("#3a5a7a r0.05", "#5a3a20 r0.05", "#e8e4da r0.1")[i % 3], sides=10) for i in range(18)]
    return out


PROPS = {
    K + "shell": prop(shell()),
    K + "stage": prop(stage(), script="haunted/attic/show"),
    K + "bench": prop(bench(), seats=[{"at": [x, 0.5, 0], "size": [0.9, 0.8, 0.44]} for x in (-0.98, 0, 0.98)]),
    K + "fortune": prop(case(), script="haunted/attic/fortune"),
    K + "marionettes": prop(rack(), script="haunted/attic/marionettes"),
    K + "shadows": prop(frame(), script="haunted/attic/shadows"),
    K + "workbench": prop(workbench()),
    K + "audience": prop([], script="haunted/attic/audience"),
    K + "carpet": prop(rug(1.5, 5.4, PLUM)),
}


def P3(*a, **k):
    return on(ATTIC, P(*a, **k))[0]


PLACED = [
    P3("attic_theater_shell", K + "shell", 0, 0),
    P3("attic_theater_stage", K + "stage", 15.96, 12.0, 180),
    P3("attic_theater_bench_1", K + "bench", 15.96, 10.0, 180),
    P3("attic_theater_bench_2", K + "bench", 15.96, 8.8, 180),
    P3("attic_theater_bench_3", K + "bench", 15.96, 7.6, 180),
    P3("attic_theater_audience", K + "audience", 15.96, 6.75),
    P3("attic_theater_fortune", K + "fortune", 15.8, 1.85),
    P3("attic_theater_shadows", K + "shadows", 18.4, 1.75),
    P3("attic_theater_marionettes", K + "marionettes", 12.09, 8.6, 90),
    P3("attic_theater_playbill", "document", 12.09, 6.3, 90, y=1.6, text="haunted_attic/playbill", standing=True, fixed=True),
    P3("attic_theater_workbench", K + "workbench", 13.35, 1.8),
    P3("attic_theater_maker", "document", 13.62, 1.95, -8, y=0.825, text="haunted_attic/maker"),
    P3("attic_theater_stool", "haunted_attic_stool", 13.3, 2.6),
    P3("attic_theater_boxes", "haunted_attic_box", 19.4, 4.3, 80),
    P3("attic_theater_boxes_b", "haunted_attic_box_small", 19.42, 4.32, 60, y=0.36),
    P3("attic_theater_lamp", "haunted_attic_lamp", 15.9, 4.5, y=3.3, drop=1.1, sort="oil", shines=True, energy=0.9),
    P3("attic_theater_lamp_desk", "haunted_attic_lamp", 13.3, 10.9, y=3.3, drop=1.2, sort="bulb"),
    P3("attic_theater_web", "haunted_attic_web", 12.12, 1.46, 0, y=2.27),
    P3("attic_theater_dust", "haunted_attic_dust", 15.9, 5, y=1.8, size=[5, 2.2, 4]),
]
GLOW = "#ffb469"
LIGHTS = on(ATTIC,
    Lt("attic_theater_light", 15.9, 4.5, 2.1, e=0.68, r=6.0, c=GLOW, panel=False), Lt("attic_theater_light_desk", 13.3, 10.9, 2.0, e=0.47, r=4.5, c=GLOW, panel=False),
    Lt("attic_theater_light_house", 16.6, 8.8, 2.7, e=0.34, r=4.5, c=GLOW, panel=False),
)
VIEWS = [{"name": "haunted_attic_theater", "level": 68, "at": [15.0, 1.65, 6.0], "yaw": -172, "pitch": -4},
    {"name": "haunted_attic_theater_north", "level": 68, "at": [15.4, 1.65, 6.4], "yaw": -14, "pitch": -4}]
