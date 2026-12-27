"""The Heavens, level 34: the loft over the stage, where Rome's weather is made by hand.

The storm machines are south of the elevator, and the firmament with its star machine is to
the northwest. The still parts are here. What moves is in game/props/rome/heavens_*.gd.
"""
from rome_kit import *

S = 3
ROPE, OLD, CHALK = "#9a835c r0.95", DARKWOOD, "#d8d3c4 r0.95"
WARM = "#ffc98e" # Lanterns, paler than the torches, or everything here is orange.
CANVASY = "#c9b690 r0.95"
LIFT = [7.25, 14.1]
PULL = [0.25, 13.55]
# The line of the thunder run, and which of its points are drops from one trough to the next.
RUN = [[6.2, 4.36, 14.1], [-6.6, 3.92, 14.1], [-6.9, 3.72, 13.8], [-6.9, 3.46, 5.4], [-6.6, 3.26, 5.05], [5.9, 2.88, 5.05], [6.2, 2.70, 5.35], [6.2, 2.42, 11.8], [6.1, 2.2, 12.15], [5.2, 1.02, 13.2], [4.9, 0.66, 13.5]]
DROPS = [2, 4, 6, 8]
DOME = (-14, -9)


def bar(a, c, w, h, mat, solid=False, drop=0.0):
    """A straight timber from one point to another. Its own x is its width and its y its height."""
    long = math.dist(a, c)
    dx, dy, dz = (c[i] - a[i] for i in range(3))
    return b(w, h, long, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2 - h / 2 - drop, (a[2] + c[2]) / 2, mat, turn=[-math.degrees(math.asin(dy / long)), math.degrees(math.atan2(dx, dz)), 0], solid=solid)


def beside(a, c, out, up):
    """The same line, moved sideways and up."""
    long = math.hypot(c[0] - a[0], c[2] - a[2])
    nx, nz = (c[2] - a[2]) / long * out, -(c[0] - a[0]) / long * out
    return [a[0] + nx, a[1] + up, a[2] + nz], [c[0] + nx, c[1] + up, c[2] + nz]


def trough():
    """Two rails with a gap, so that the shot can be seen from below, in iron hangers."""
    parts, r = [], 0.082
    for i, (a, c) in enumerate(zip(RUN, RUN[1:])):
        if i + 1 in DROPS or i == len(RUN) - 2: # The fall between two troughs has a catch box instead.
            m = [(p + q) / 2 for p, q in zip(a, c)]
            if i < len(RUN) - 2:
                parts += [b(0.7, 0.04, 0.7, m[0], c[1] - r - 0.09, m[2], OLD), *[b(w, 0.32, d, m[0] + x, c[1] - r - 0.05, m[2] + z, PLANK) for w, d, x, z in WALLS[DROPS.index(i + 1)]]]
            continue
        for side in (-1, 1):
            p, q = beside(a, c, side * 0.062, -r - 0.012)
            parts.append(bar(p, q, 0.05, 0.05, PLANK))
            p, q = beside(a, c, side * 0.125, -0.02)
            parts.append(bar(p, q, 0.028, 0.17, PLANK))
        n = max(int(math.dist(a, c) / 1.5), 1)
        for k in range(n + 1):
            t = min(max(k / n, 0.02), 0.98)
            m = [p + (q - p) * t for p, q in zip(a, c)]
            east = abs(c[0] - a[0]) > abs(c[2] - a[2])
            parts.append(b(0.05 if east else 0.38, 0.05, 0.38 if east else 0.05, m[0], m[1] - r - 0.115, m[2], OLD))
            if m[1] > 2 and k % 2 == 0:
                for side in (-1, 1):
                    x, z = (m[0], m[2] + side * 0.17) if east else (m[0] + side * 0.17, m[2])
                    parts.append(b(0.022, 5.2 - m[1] + r + 0.1, 0.022, x, m[1] - r - 0.1, z, IRON))
    # The box at the bottom, lined with iron, and the covered way to the lift.
    kx, _, kz = RUN[-1]
    parts += [s(0.8, 0.5, 0.05, kx - 0.1, 0, kz + 0.4, PLANK), s(0.8, 0.5, 0.05, kx - 0.1, 0, kz - 0.4, PLANK), s(0.05, 0.5, 0.85, kx - 0.5, 0, kz, PLANK), s(0.05, 0.42, 0.85, kx + 0.3, 0, kz, PLANK), b(0.76, 0.3, 0.76, kx - 0.1, 0.02, kz, "#201d1b r0.9"),
              *[b(0.86, 0.05, 0.9, kx - 0.1, y, kz, IRON) for y in (0.08, 0.36)],
              s(1.75, 0.6, 0.42, 6.05, 0, 14.05, PLANK), b(1.75, 0.04, 0.5, 6.05, 0.6, 14.05, OLD),
              bar([5.6, 0, 12.75], [5.6, 1.45, 12.75], 0.08, 0.08, PLANK), s(0.08, 1.2, 0.08, 5.35, 0, 12.7, PLANK), s(0.08, 1.95, 0.08, 6.2, 0, 12.45, PLANK)]
    lx, lz = LIFT # The lift: four posts, a wheel at each end, and the buckets from the script.
    parts += [*[s(0.07, 5.15, 0.07, lx + x, 0, lz + z, PLANK) for x in (-0.24, 0.24) for z in (-0.24, 0.24)], *[b(0.55, 0.06, 0.05, lx, y, lz + z, OLD) for y in (0.9, 2.1, 3.3, 4.1) for z in (-0.24, 0.24)],
              cyl(0.3, 0.12, lx, 4.94, lz, IRON, turn=[90, 0, 0]), *[b(0.012, 4.7, 0.03, lx + x, 0.3, lz, IRON) for x in (-0.16, 0.16)], hit(0.55, 2.4, 0.55, lx, 0, lz)]
    # The rope that lifts the gate, over a block and down to where a hand can reach it.
    parts += [tube([[6.05, 4.62, 13.9], [PULL[0], 4.75, 13.9], [PULL[0], 1.3, PULL[1]]], 0.01, ROPE), sph(0.07, 0.1, 0.07, PULL[0], 1.22, PULL[1], CRIMSON, sides=10), cyl(0.12, 0.05, PULL[0], 4.7, 13.9, IRON, turn=[90, 0, 0])]
    return [{**p, "at": [p["at"][0], p["at"][1], rn(p["at"][2] - 8)]} for p in parts]


# The three sides of each catch box that the shot runs against.
WALLS = [[(0.04, 0.7, -0.33, 0), (0.7, 0.04, 0, 0.33)], [(0.04, 0.7, -0.33, 0), (0.7, 0.04, 0, -0.33)], [(0.04, 0.7, 0.33, 0), (0.7, 0.04, 0, -0.33)], [(0.04, 0.7, 0.33, 0)]]


def ring(r, tubes, y, mat, n=48):
    return tube([[r * math.cos(2 * math.pi * i / n), 0, r * math.sin(2 * math.pi * i / n)] for i in range(n + 1)], tubes, mat, 0, y, 0, sides=6)


def firmament():
    """The outside of the dome: canvas over ribs, a hoop, and the irons it hangs by."""
    rim, w, h = 2.95, 5.55, 2.13
    outline = [[w * math.cos(math.pi / 2 * i / 12), h * math.sin(math.pi / 2 * i / 12)] for i in range(13)]
    parts = [lathe(outline, 0, rim, 0, CANVAS, sides=48),
             lathe([[w - 0.08, -0.0], [w + 0.09, 0.0], [w + 0.09, 0.26], [w - 0.08, 0.26], [w - 0.08, 0.0]], 0, rim - 0.26, 0, PLANK, sides=48),
             lathe([[w + 0.1, 0], [w + 0.12, 0.02], [w + 0.1, 0.04]], 0, rim - 0.05, 0, GOLD, sides=48), lathe([[w - 0.085, 0], [w - 0.1, 0.012], [w - 0.085, 0.024]], 0, rim - 0.25, 0, GOLD, sides=48)]
    for i in range(24): # Ribs over the canvas.
        a = 2 * math.pi * i / 24
        parts.append(tube([[(p[0] + 0.02) * math.cos(a), p[1] + 0.01, (p[0] + 0.02) * math.sin(a)] for p in outline[:-2:2]], 0.022, OLD, 0, rim, 0, sides=5))
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        parts.append(b(0.026, 5.2 - rim, 0.026, (w + 0.05) * math.cos(a), rim, (w + 0.05) * math.sin(a), IRON))
    return parts


def lantern():
    """The cradle of the star machine: an iron-bound frame, a meridian ring and an hour dial."""
    high = math.radians(42)
    c, y0 = 0.47, 1.3
    ax = lambda r: [0, r * math.sin(high), -r * math.cos(high)]
    parts = [s(1.5, 0.12, 1.1, 0, 0, 0, PLANK, r=0.02), b(1.36, 0.06, 0.96, 0, 0.12, 0, OLD, r=0.015)]
    n = ax(0.55)
    parts += [tube([[0, 0.18, n[2]], [0, y0 + n[1], n[2]]], 0.04, PLANK), tube([[0, 0.18, -n[2]], [0, y0 - n[1], -n[2]]], 0.04, PLANK),
              *[bar([x, 0.18, n[2] * 0.5], [0, y0 + n[1] - 0.35, n[2]], 0.05, 0.05, PLANK) for x in (-0.35, 0.35)],
              ring(c, 0.014, y0, GOLD, 40), tube([[0, y0 + c * math.sin(a), c * math.cos(a)] for a in [2 * math.pi * i / 40 for i in range(41)]], 0.014, GOLD, sides=6),
              *[tube([[x * c, y0, 0], [x * (c + 0.12), 0.9, 0], [x * 0.52, 0.18, 0]], 0.028, PLANK) for x in (-1, 1)],
              # The post of the wheel, and the dial of hours.
              s(0.1, 0.98, 0.1, 0.78, 0, 0.32, PLANK), bar([0.78, 0.92, 0.2], [0.42, 1.1, 0.05], 0.03, 0.03, IRON),
              s(0.08, 1.1, 0.08, -0.78, 0, 0.3, PLANK), cyl(0.44, 0.025, -0.78, 1.168, 0.355, "#d9c79c r0.8", turn=[90, 0, 0]), tube([[-0.78 + 0.22 * math.cos(a), 1.18 + 0.22 * math.sin(a), 0.368] for a in [2 * math.pi * i / 28 for i in range(29)]], 0.01, GOLD, sides=5)]
    for i in range(12):
        a = 2 * math.pi * i / 12
        parts.append(b(0.011, 0.045 if i % 3 else 0.07, 0.004, -0.78 + 0.18 * math.sin(a), 1.18 + 0.18 * math.cos(a) - 0.025, 0.37, INK, turn=[0, 0, -30 * i]))
    return parts + [hit(1.2, 1.7, 0.7, 0, 0, -0.1)]


def windlass():
    pts = arc(0, 0, 0.34, 28, 152, 14)
    parts = [*[s(0.12, 1.75, 0.14, x, 0, 0, PLANK) for x in (-0.62, 0.62)], b(1.5, 0.12, 0.16, 0, 1.72, 0, PLANK), *[s(0.14, 0.1, 0.9, x, 0, 0, PLANK) for x in (-0.62, 0.62)],
             *[bar([x, 0.1, z], [x, 0.9, z * 0.15], 0.07, 0.07, PLANK) for x in (-0.62, 0.62) for z in (-0.38, 0.38)],
             cyl(0.26, 1.1, 0, 0.45, 0, PLANK, turn=[0, 0, 90]), *[tube([[-0.5 + 0.05 * i, 0, 0.135], [-0.5 + 0.05 * i, 0.095, 0.095], [-0.5 + 0.05 * i, 0.135, 0], [-0.5 + 0.05 * i, 0.095, -0.095], [-0.5 + 0.05 * i, 0, -0.135]], 0.016, ROPE, 0, 1.0, 0, sides=5) for i in range(21)],
             *[tube([[x, 1.12, -0.05], [x * 1.6, 5.1, -0.4]], 0.011, ROPE) for x in (-0.4, -0.1, 0.25)],
             # The dial it points at.
             prism([[-0.46, 0], [0.46, 0]] + [[p[0] * 1.42, p[1] * 1.12] for p in pts], 0.03, 0, 1.86, 0.03, "#d9c79c r0.8"), hit(1.4, 1.8, 0.5, 0, 0, 0)]
    for i, a in enumerate((-62, -31, 0, 24.8, 62)):
        r = math.radians(a)
        parts.append(b(0.012, 0.05, 0.004, -math.sin(r) * 0.35, 1.955 + math.cos(r) * 0.35 - 0.0, 0.05, INK, turn=[0, 0, a]))
    return parts


def wind_frame():
    c, r = [0, 1.02], 0.55
    strap = [[c[0] + (r + d) * math.cos(math.radians(a)), (r + d) * math.sin(math.radians(a)) + 0.2] for d, seq in ((0, range(-5, 186, 10)), (0.012, range(185, -6, -10))) for a in seq]
    return [prism(strap, 0.8, 0, c[1] - 0.2, 0, CANVAS), *[b(0.012, 0.75, 0.8, x * 0.558, 0.24, 0, CANVAS) for x in (-1, 1)], b(1.3, 0.05, 0.05, 0, 0.22, 0.36, OLD), b(1.3, 0.05, 0.05, 0, 0.22, -0.36, OLD),
            *[bar([x * 0.62, 0, z], [x * 0.04, 1.04, z], 0.08, 0.08, PLANK) for x in (-1, 1) for z in (-0.54, 0.54)], *[s(1.36, 0.08, 0.09, 0, 0, z, PLANK) for z in (-0.54, 0.54)], *[b(0.09, 0.09, 1.2, x * 0.62, 0.0, 0, PLANK) for x in (-1, 1)],
            *[b(0.12, 0.12, 0.1, 0, 0.96, z, IRON) for z in (-0.54, 0.54)], b(0.07, 0.07, 1.0, 0.86, 3.35, 0, OLD), hit(1.3, 1.5, 1.1, 0, 0, 0)]


def rain_frame():
    return [*[bar([x, 0, z * 1.6], [0, 1.24, z], 0.075, 0.075, PLANK) for x in (-0.42, 0.42) for z in (-0.22, 0.22)], cyl(0.05, 0.56, 0, 0.96, 0, IRON, turn=[90, 0, 0]), b(0.6, 0.05, 0.05, 0, 0.4, 0.3, OLD), b(0.6, 0.05, 0.05, 0, 0.4, -0.3, OLD),
            tube([[0.9, 1.1, 0], [0.98, 0.5, 0]], 0.008, ROPE), sph(0.2, 0.26, 0.2, 0.98, 0.26, 0, CANVAS, sides=10), hit(1.0, 1.5, 0.6, 0, 0, 0)]


def sheet_frame():
    return [*[s(0.1, 2.75, 0.1, x, 0, 0, PLANK) for x in (-0.78, 0.78)], b(1.8, 0.12, 0.12, 0, 2.7, 0, PLANK), *[s(0.12, 0.09, 0.8, x, 0, 0, PLANK) for x in (-0.78, 0.78)], *[bar([x, 0.09, z], [x, 0.7, z * 0.1], 0.06, 0.06, PLANK) for x in (-0.78, 0.78) for z in (-0.34, 0.34)],
            b(1.1, 0.05, 0.045, 0, 2.47, 0, OLD), *[b(0.014, 0.24, 0.014, x, 2.5, 0, IRON) for x in (-0.42, 0.42)], *[cyl(0.03, 0.03, x, 0.62, 0.02, "#8a5a34 r0.5", turn=[90, 0, 0]) for x in (-0.4, 0.4)]]


def flash_box():
    return [s(0.5, 0.05, 0.5, 0, 0, 0, OLD, r=0.01), *[bar([x, 0, z], [x * 0.35, 1.05, z * 0.35], 0.05, 0.05, PLANK) for x in (-0.22, 0.22) for z in (-0.22, 0.22)], s(0.95, 0.05, 0.4, 0.12, 1.05, 0, PLANK, r=0.01),
            b(0.5, 0.42, 0.012, -0.02, 1.1, -0.2, "#6d6f6c r0.5 m0.7"), *[b(0.012, 0.42, 0.16, x, 1.1, -0.12, "#6d6f6c r0.5 m0.7") for x in (-0.27, 0.23)], b(0.52, 0.02, 0.17, -0.02, 1.52, -0.12, "#4e4f4d r0.6 m0.6"),
            cyl(0.05, 0.28, 0, 1.12, 0, "#e8dcc0 r0.6"), cyl(0.12, 0.02, 0, 1.1, 0, IRON), # The candle.
            find("bowl_clay", 0.48, 1.1, -0.1, scale=0.7), sph(0.07, 0.03, 0.07, 0.48, 1.106, -0.1, "#c98a2e r0.8", sides=10), hit(0.9, 1.5, 0.45, 0.1, 0, 0)]


def fog_pot():
    return [lathe([[0, 0], [0.16, 0.02], [0.29, 0.13], [0.33, 0.26], [0.3, 0.36], [0.32, 0.4], [0.29, 0.4], [0.27, 0.34], [0, 0.33]], 0, 0.42, 0, IRON, sides=22), *[tube([[0.28 * math.cos(a), 0.55, 0.28 * math.sin(a)], [0.4 * math.cos(a), 0, 0.4 * math.sin(a)]], 0.02, IRON) for a in (0.5, 2.6, 4.7)],
            *[tube([[0.33 * x, 0.72, -0.05], [0.4 * x, 0.76, 0], [0.33 * x, 0.72, 0.05]], 0.012, IRON) for x in (-1, 1)], lathe([[0, 0], [0.42, 0], [0.45, 0.012], [0.462, 0.05], [0.465, 0.085], [0.455, 0.097], [0.42, 0.097], [0.4, 0.085], [0.375, 0.035], [0, 0.03]], 0, 0, 0, CLAY, sides=36),
            *thing("embers", 0, 0.03, 0), hit(0.75, 0.85, 0.75, 0, 0, 0)]


def desk():
    return [*[s(0.09, 0.98, 0.09, x, 0, z, PLANK) for x in (-0.6, 0.6) for z in (-0.28, 0.24)], s(1.34, 0.06, 0.76, 0, 0.74, 0, PLANK, r=0.01), *[prism([[-0.4, 0], [0.4, 0], [0.4, 0.08], [-0.4, 0.6]], 0.035, x, 0.8, 0.02, PLANK, turn=[0, -90, 0]) for x in (-0.585, 0.585)],
            b(1.2, 0.03, 0.72, 0, 1.03, 0.02, OLD, turn=[34, 0, 0]), b(1.25, 0.07, 0.05, 0, 0.3, -0.28, OLD), *[s(0.1, 2.35, 0.1, x, 0, -0.52, PLANK) for x in (-0.68, 0.68)], b(1.6, 0.14, 0.16, 0, 2.3, -0.52, PLANK), b(1.4, 0.05, 0.12, 0, 1.18, -0.55, OLD),
            *[cyl(0.13, 0.05, -0.44 + 0.22 * i, 2.5, -0.5, IRON, turn=[0, 0, 90]) for i in range(5)],
            tube([[0.62, 1.3, -0.46], [0.62, 1.42, -0.36], [0.62, 1.4, -0.34]], 0.01, IRON), lathe([[0.055, 0], [0.04, 0.03], [0.03, 0.08], [0.012, 0.1]], 0.62, 1.3, -0.34, GOLD, sides=14), hit(1.3, 1.1, 0.7, 0, 0, 0)]


def trap():
    """A raised frame with its grating thrown back, and the Forum inside it."""
    half, t = 0.62, 0.09
    parts = [*[s(2 * half + 2 * t, 0.36, t, 0, 0, z * (half + t / 2), PLANK) for z in (-1, 1)], *[s(t, 0.36, 2 * half, x * (half + t / 2), 0, 0, PLANK) for x in (-1, 1)], hit(2 * half, 0.2, 2 * half, 0, 0, 0),
             b(2 * half, 0.03, 2 * half, 0, 0.0, 0, "#241c17 r0.95"), b(1.18, 0.02, 1.18, 0, 0.03, 0, "#6d5b45 r0.95"), b(0.44, 0.004, 0.72, 0, 0.048, 0.08, "#8c8577 r0.9"), *[b(0.012, 0.003, 1.18, x, 0.0485, 0, "#4c4a48 r0.9") for x in (-0.235, 0.235)], b(1.18, 0.003, 0.02, 0, 0.0487, 0.47, "#4c4a48 r0.9")]
    stone, warm, roof, glow_ = "#cfc6b2 r0.8", "#a08a6c r0.9", "#744a3a r0.95", "#ffc070 g1.2"
    rail_y = 0.36 # Bars across, and the leaf of the grating leaning back.
    parts += [bar([-0.6 + 0.2 * i, 0.37, -0.68], [-0.6 + 0.2 * i, 1.22, -1.0], 0.03, 0.035, IRON) for i in range(7)] + [b(1.3, 0.04, 0.04, 0, 0.37 + 0.85 * k, -0.68 - 0.32 * k, IRON) for k in (0, 0.5, 1)]
    def front(x, z, w, d, h, turn=0, n=6, m=stone):
        c_, s_ = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        at = lambda u, v: (x + u * c_ + v * s_, z - u * s_ + v * c_)
        out = [b(w * 1.1, h * 0.12, d * 1.06, x, 0.05, z, m, turn=[0, turn, 0]), b(w * 0.72, h * 0.62, d * 0.7, *(lambda p: (p[0], 0.05 + h * 0.1, p[1]))(at(0, -d * 0.1)), warm, turn=[0, turn, 0]),
               prism([[-w * 0.54, 0], [w * 0.54, 0], [0, h * 0.26]], d * 1.04, x, 0.05 + h * 0.74, z, roof, turn=[0, turn, 0]), prism([[-w * 0.54, 0], [w * 0.54, 0], [0, h * 0.26]], 0.006, *(lambda p: (p[0], 0.052 + h * 0.74, p[1]))(at(0, d * 0.52)), m, turn=[0, turn, 0])]
        for i in range(n):
            px, pz = at(-w * 0.46 + w * 0.92 * i / (n - 1), d * 0.46)
            out.append(b(0.011, h * 0.64, 0.011, px, 0.05 + h * 0.1, pz, m))
        return out
    parts += front(0, -0.5, 0.36, 0.16, 0.2) + front(-0.42, -0.36, 0.26, 0.2, 0.15, 90) + front(0.42, -0.34, 0.26, 0.2, 0.15, -90) + front(-0.42, 0.02, 0.34, 0.2, 0.13, 90, 8) + front(0.42, 0.0, 0.26, 0.2, 0.13, -90)
    parts += [b(0.13, 0.03, 0.06, -0.02, 0.05, -0.33, stone), b(0.03, 0.01, 0.012, -0.02, 0.08, -0.32, CRIMSON), *[cyl(0.014, 0.09, x, 0.05, -0.2, stone) for x in (-0.17, 0.17)], b(0.02, 0.03, 0.02, 0.12, 0.05, 0.2, stone), b(0.02, 0.03, 0.02, -0.14, 0.05, 0.3, stone)]
    import random
    dice = random.Random(15)
    spots = [(x, z) for x in (-0.52, -0.4, -0.29, 0.29, 0.4, 0.52) for z in (0.22, 0.32, 0.41, 0.53)] + [(-0.18 + 0.12 * i, 0.55) for i in range(4)] + [(x, z) for x in (-0.55, 0.55) for z in (-0.18, -0.1)] + [(x, -0.55) for x in (-0.5, -0.38, -0.27, 0.28, 0.4, 0.51)]
    for x, z in spots:
        w, d, h = dice.uniform(0.07, 0.1), dice.uniform(0.06, 0.09), dice.uniform(0.04, 0.1)
        yaw = dice.choice((0, 90))
        parts += [b(w, h, d, x, 0.05, z, dice.choice((warm, "#b89a78 r0.9", "#8f5b45 r0.9")), turn=[0, yaw, 0]), prism([[-d * 0.58, 0], [d * 0.58, 0], [0, 0.026]], w * 1.08, x, 0.05 + h, z, roof, turn=[0, yaw + 90, 0])]
        if dice.random() < 0.5:
            parts.append(b(0.008, 0.012, d * 1.03 if yaw == 0 else w * 1.03, x, 0.05 + h * 0.5, z, glow_))
    return parts


def bench():
    return [s(1.9, 0.08, 0.62, 0, 0.79, 0, PLANK, r=0.008), *[s(0.11, 0.79, 0.11, x, 0, z, PLANK) for x in (-0.8, 0.8) for z in (-0.22, 0.22)], b(1.6, 0.05, 0.5, 0, 0.2, 0, PLANK), b(1.7, 0.1, 0.03, 0, 0.66, 0.24, OLD), b(0.3, 0.16, 0.05, -0.66, 0.66, 0.36, PLANK), cyl(0.045, 0.2, -0.66, 0.66, 0.36, OLD, turn=[90, 0, 0]), b(0.22, 0.02, 0.02, -0.66, 0.73, 0.47, OLD),
            # A star cut out and half painted, a glue pot, and boards on the shelf under it.
            prism([[0.13 * (1 if i % 2 == 0 else 0.45) * math.sin(math.pi * i / 5), 0.13 * (1 if i % 2 == 0 else 0.45) * math.cos(math.pi * i / 5) + 0.13] for i in range(10)], 0.018, 0.78, 0.75, -0.12, GOLD, turn=[90, 0, 0]), *[b(1.4 - 0.1 * i, 0.03, 0.16, 0.05 * i, 0.25 + 0.035 * i, -0.08 + 0.06 * i, PLANK) for i in range(4)],
            find("pot_cooking", 0.62, 0.87, 0.16, scale=0.55), tube([[0.62, 0.93, 0.16], [0.69, 1.05, 0.17]], 0.007, WOOD),
            *[sph(0.05 + 0.03 * (i % 3), 0.02, 0.05, -0.8 + 0.13 * i, 0, 0.5 + 0.12 * (i * 7 % 4), "#d6b684 r0.95", sides=6) for i in range(13)], hit(1.9, 0.87, 0.62, 0, 0, 0)]


def hills():
    """The frame of the painted dawn, with three rows of hills for the sun to come up behind."""
    row = lambda seed, base, tall: [[-1.42, 0]] + [[-1.42 + 2.84 * i / 24, base + tall * (0.5 + 0.5 * math.sin(i * 0.55 + seed)) * (0.6 + 0.4 * math.sin(i * 0.23 + seed * 2))] for i in range(25)] + [[1.42, 0]]
    parts = [*[s(0.09, 2.6, 0.12, x, 0, -0.06, PLANK) for x in (-1.5, 1.5)], b(3.2, 0.12, 0.14, 0, 2.52, -0.06, PLANK), s(3.0, 0.92, 0.1, 0, 0, -0.06, PLANK), b(3.1, 0.05, 0.36, 0, 0.92, 0.06, PLANK),
             *[b(0.4, 0.03, 0.3, x, 0, 0.0, OLD) for x in (-1.5, 1.5)]]
    for i, (seed, base, tall, z, color) in enumerate(((0.4, 0.2, 0.22, 0.02, "#4c4a63 r0.95"), (2.1, 0.12, 0.2, 0.09, "#3c4a44 r0.95"), (4.0, 0.05, 0.16, 0.16, "#2f3a2c r0.95"))):
        parts.append(prism(row(seed, base, tall), 0.012, 0, 0.96, z, color))
    for x in (0.55, 0.68, 0.81): # The Capitol, directly here.
        parts.append(b(0.02, 0.09, 0.01, x, 1.19, 0.075, "#cfc6b2 r0.8"))
    parts += [b(0.36, 0.02, 0.012, 0.68, 1.28, 0.075, "#cfc6b2 r0.8"), prism([[-0.19, 0], [0.19, 0], [0, 0.07]], 0.012, 0.68, 1.3, 0.075, "#cfc6b2 r0.8")]
    return parts


def moon_box():
    return [*[bar([x, 0, z], [x * 0.7, 0.86, z * 0.7], 0.05, 0.05, PLANK) for x in (-0.24, 0.24) for z in (-0.16, 0.16)], s(0.6, 0.05, 0.38, 0, 0.84, 0, PLANK), s(0.52, 0.8, 0.32, 0, 0.89, 0, "#2c2622 r0.8"), b(0.58, 0.04, 0.36, 0, 1.69, 0, OLD), lathe([[0.09, 0], [0.08, 0.1], [0.12, 0.13], [0, 0.17]], 0, 1.73, 0, "#4e4f4d r0.6 m0.6", sides=14),
            tube([[0.235 * math.cos(a), 0.235 * math.sin(a), 0] for a in [2 * math.pi * i / 30 for i in range(31)]], 0.016, GOLD, 0, 1.36, 0.172, sides=6), b(0.3, 0.14, 0.01, 0, 0.93, 0.165, OLD), sph(0.03, 0.03, 0.03, 0.1, 0.98, 0.18, GOLD, sides=8), hit(0.55, 1.75, 0.38, 0, 0, 0)]


def post(height=2.4):
    return [s(0.14, height, 0.14, 0, 0, 0, PLANK), s(0.55, 0.08, 0.5, 0, 0, 0, OLD), *[bar([x, 0.06, 0], [0, 0.6, 0], 0.06, 0.06, PLANK) for x in (-0.24, 0.24)]]


def nest():
    import random
    dice = random.Random(3)
    parts = [bar([-0.7, -0.62, 0], [0.45, 0.32, 0], 0.14, 0.14, TIMBER, drop=0.09)]
    for i in range(46):
        a, r, y = dice.uniform(0, 6.28), dice.uniform(0.09, 0.14), dice.uniform(0, 0.08)
        parts.append(tube([[r * math.cos(a + t), y + dice.uniform(-0.01, 0.02), r * math.sin(a + t)] for t in (0, 0.5, 1.0, 1.5)], 0.0035, dice.choice((STRAW, "#7a6040 r0.95", "#9a8558 r0.95")), sides=4))
    return parts + [sph(0.2, 0.05, 0.2, 0, -0.005, 0, "#6a5438 r0.95", sides=10)]


def supper():
    return [s(1.1, 0.05, 0.62, 0, 0.69, 0, PLANK, r=0.01), *[s(0.07, 0.69, 0.07, x, 0, z, PLANK) for x in (-0.46, 0.46) for z in (-0.24, 0.24)],
            find("mug", 0.33, 0.74, -0.06, scale=0.75), find("jug_clay", 0.41, 0.74, -0.2, 190, 0.85), find("onion", -0.36, 0.74, -0.12, 30), b(0.42, 0.006, 0.28, -0.1, 0.74, 0.06, "#d9d0bd r0.95"), b(0.2, 0.012, 0.022, -0.02, 0.747, 0.17, "#8d9094 r0.35 m0.9"), b(0.09, 0.02, 0.026, -0.16, 0.747, 0.17, OLD),
            hit(1.1, 0.74, 0.62, 0, 0, 0)]


def flats():
    """Scenery nobody needs tonight, leaning on the wall: painted wood on frames, a door, half a chariot."""
    lean = [-7, 0, 0]
    parts = []
    for i, (x, w, h, mat) in enumerate(((-1.35, 1.5, 3.0, "#5a6470 r0.95"), (0.1, 1.3, 2.7, "#8f5b45 r0.95"), (1.3, 1.2, 3.2, "#6d7556 r0.95"))):
        z = 0.32 + 0.09 * i
        parts += [b(w, h, 0.02, x, 0, z - 0.03, CANVASY, turn=lean), *[b(0.08, h, 0.04, x + e * (w / 2 - 0.04), 0, z, PLANK, turn=lean) for e in (-1, 1)], *[b(w, 0.08, 0.04, x, y, z - 0.03 - (y - h / 2) * 0.122 + 0.02, PLANK, turn=lean) for y in (0.05, h * 0.5, h - 0.12)]]
        for k in range(6): # The painted side shows at the edges, and through the thin places.
            parts.append(b(0.05 + 0.03 * (k % 3), 0.2, 0.004, x - w * 0.36 + 0.14 * k * w * 0.9, h * (0.2 + 0.11 * (k * 2 % 5)), z + 0.012 - (h * (0.3 + 0.11 * (k * 2 % 5)) - h / 2) * 0.122, mat, turn=lean))
    wheel = [[0.42 * math.cos(2 * math.pi * i / 28), 0.42 * math.sin(2 * math.pi * i / 28) + 0.42, 0] for i in range(29)]
    parts += [tube(wheel, 0.03, "#7c2f25 r0.7", 0.55, 0.02, 0.72, sides=6), *[b(0.8, 0.035, 0.02, 0.55, 0.42, 0.72, "#b8923f r0.5 m0.6", turn=[0, 0, 45 * k]) for k in range(4)], sph(0.12, 0.12, 0.08, 0.55, 0.38, 0.72, GOLD, sides=10)]
    return parts + [hit(4.0, 2.4, 0.55, 0, 0, 0.28)]


def truss(span):
    """A tie beam, its king post and struts, and pegs. The underside of the beam is at 4.5."""
    h = span / 2
    return [b(span, 0.3, 0.24, 0, 4.5, 0, TIMBER), b(0.2, 0.42, 0.18, 0, 4.78, 0, TIMBER), *[bar([x * h * 0.9, 4.78, 0], [x * 0.2, 5.2, 0], 0.12, 0.12, TIMBER) for x in (-1, 1)],
            *[bar([x * h, 3.45, 0], [x * (h - 1.1), 4.52, 0], 0.13, 0.15, TIMBER) for x in (-1, 1)], *[b(0.06, 0.34, 0.27, x * h * 0.55, 4.48, 0, IRON) for x in (-1, 1)]]


def walk(long):
    """A gangway hung under the beams, out of reach, with things left along it."""
    parts = [*[b(long, 0.035, 0.24, 0, 0, z, PLANK) for z in (-0.27, 0, 0.27)], *[b(0.07, 0.07, 0.95, -long / 2 + 0.4 + i * (long - 0.8) / 5, -0.07, 0, OLD) for i in range(6)],
             *[b(0.02, 1.25, 0.02, -long / 2 + 0.4 + i * (long - 0.8) / 5, 0, z, ROPE) for i in range(6) for z in (-0.45, 0.45)], *[tube([[-long / 2, 0.8, z], [-long / 4, 0.74, z], [0, 0.8, z], [long / 4, 0.74, z], [long / 2, 0.8, z]], 0.014, ROPE) for z in (-0.45, 0.45)]]
    for x in (-long * 0.31, long * 0.12, long * 0.36):
        parts += [tube([[x + 0.13 * math.cos(a), 0.04 + 0.006 * a, 0.13 * math.sin(a)] for a in [0.45 * i for i in range(43)]], 0.013, ROPE, sides=5)]
    return parts


def sandbags(n):
    parts = []
    for i in range(n):
        x, up = (i - (n - 1) / 2) * 0.34, (i * 37 % 11) * 0.11
        parts += [tube([[x, 1.05, 0.03], [x, 5.1, 0.03]], 0.011, ROPE), lathe([[0, 0], [0.09, 0.01], [0.115, 0.16], [0.09, 0.3], [0.03, 0.35], [0.05, 0.39], [0, 0.39]], x, 2.3 + up, 0.08, CANVAS, sides=12), cyl(0.032, 0.34, x, 0.92, 0.03, "#8a5a34 r0.5"),
                  *[tube([[x - 0.05, 1.02, 0.05], [x + 0.05, 1.12, 0.06], [x - 0.05, 1.14, 0.05], [x + 0.05, 1.0, 0.06]], 0.012, ROPE, sides=5)], tube([[x + 0.07 * math.cos(a), 0.78 + 0.1 * math.sin(a), 0.07] for a in [2 * math.pi * k / 14 for k in range(15)]], 0.022, ROPE, sides=5)]
        # A cord round the throat with its ends hanging, the sack's two seams and a patch.
        parts += [tube([[x + 0.042 * math.cos(a), 2.648 + up, 0.08 + 0.042 * math.sin(a)] for a in [2 * math.pi * k / 10 for k in range(11)]], 0.008, ROPE, sides=5), tube([[x, 2.648 + up, 0.125], [x + 0.03, 2.6 + up, 0.152], [x + 0.022, 2.53 + up, 0.185]], 0.006, ROPE, sides=5),
                  *[tube([[x + d * r, 2.3 + up + y, 0.08 + 0.93 * r] for r, y in ((0.091, 0.012), (0.117, 0.16), (0.092, 0.298))], 0.004, "#6e5c40 r1", sides=4) for d in (-0.4, 0.4)],
                  b(0.06, 0.05, 0.006, x + (0.012 if i % 2 else -0.016), 2.4 + up, 0.193, ["#7d6a4c r1", "#8a3a30 r1", "#4d5a68 r1"][i % 3], turn=[0, 0, 8 * (i % 3) - 8])]
    return [b(n * 0.34 + 0.2, 0.1, 0.1, 0, 1.03, -0.02, PLANK), *[s(0.1, 1.1, 0.1, x * (n * 0.17), 0, -0.04, PLANK) for x in (-1, 1)]] + parts


def lamp_():
    return [lathe([[0.05, 0], [0.075, 0.0], [0.08, 0.02], [0, 0.02]], 0, 0, 0, IRON, sides=10), *[b(0.008, 0.2, 0.008, x, 0.02, z, IRON) for x in (-0.055, 0.055) for z in (-0.055, 0.055)], lathe([[0.09, 0], [0.03, 0.07], [0, 0.08]], 0, 0.22, 0, IRON, sides=10), tube([[0.0, 0.3, -0.03], [0, 0.35, 0], [0, 0.3, 0.03]], 0.005, IRON), tube([[0, 0.34, 0], [0, 1.0, 0]], 0.006, ROPE), cyl(0.03, 0.05, 0, 0.02, 0, "#e8dcc0 r0.6")]


def studs(long, height=5.2):
    """The bones of a wall: uprights, a rail and a brace, so that no wall is only boards."""
    n = max(round(long / 2.4), 1)
    parts = [b(0.17, height, 0.13, -long / 2 + 0.1 + (long - 0.2) * i / n, 0, 0.065, TIMBER) for i in range(n + 1)] + [b(long, 0.16, 0.1, 0, 3.0, 0.05, TIMBER), b(long, 0.14, 0.12, 0, 0, 0.06, TIMBER)]
    for i in range(n):
        x0, x1 = (-long / 2 + 0.1 + (long - 0.2) * (i + k) / n for k in (0, 1))
        if i % 2 == 0:
            parts.append(bar([x0, 3.1, 0.05], [x1, height - 0.1, 0.05], 0.09, 0.14, TIMBER))
    return parts


def rolls():
    """Rolled cloths in brackets on the wall, each with a stroke of its own color on the end."""
    parts = []
    for i, (w, r, c) in enumerate(((3.4, 0.09, "#4d6f8a r0.9"), (3.0, 0.11, "#7c2f25 r0.9"), (3.3, 0.08, "#56704f r0.9"), (2.7, 0.1, "#b8923f r0.9"), (3.2, 0.09, "#5a6470 r0.9"))):
        y = 0.75 + 0.34 * i
        parts += [cyl(2 * r, w, 0.08 * (i % 3 - 1), y - w / 2 + 0.02, 0.2, CANVASY if i % 2 else CANVAS, turn=[0, 0, 90]), *[cyl(2 * r + 0.006, 0.12, 0.08 * (i % 3 - 1) + e * (w / 2 - 0.2), y - 0.04, 0.2, c, turn=[0, 0, 90]) for e in (-1, 1)], cyl(0.04, w + 0.3, 0.08 * (i % 3 - 1), y - w / 2 - 0.13, 0.2, WOOD, turn=[0, 0, 90]),
                  *[b(0.07, 0.06, 0.36, x, y - r - 0.05, 0.18, PLANK) for x in (-1.1, 1.1)]]
    return parts + [*[b(0.12, 2.2, 0.07, x, 0.4, 0.035, PLANK) for x in (-1.1, 1.1)], hit(3.4, 2.4, 0.36, 0, 0, 0.18)]


def shelf():
    """Paint, spare stars and small suns."""
    import random
    dice = random.Random(8)
    parts = [*[s(0.05, 2.0, 0.34, x, 0, 0.17, PLANK) for x in (-0.95, 0.95)], *[b(1.9, 0.035, 0.34, 0, y, 0.17, PLANK) for y in (0.1, 0.62, 1.14, 1.66)], hit(1.95, 2.0, 0.34, 0, 0, 0.17)]
    for y in (0.135, 0.655, 1.175):
        x = -0.84
        while x < 0.84:
            r, kind = dice.uniform(0.05, 0.085), dice.random()
            if kind < 0.6:
                c = dice.choice(("#4d6f8a r0.5", "#7c2f25 r0.5", "#b8923f r0.5", "#e6ddc8 r0.5", "#2f3a4e r0.5", "#56704f r0.5"))
                h = r * dice.uniform(1.5, 2.3)
                parts += [find("pot_cooking", x, y, 0.17, 61 * len(parts), r / 0.11), cyl(r * 1.4, 0.006, x, y + r * 1.3, 0.17, c), b(0.012, 0.05, 0.004, x + r * 0.3, y + r * 0.75, 0.17 + r * 0.95, c)]
            elif kind < 0.8:
                star = [[r * 1.5 * (1 if i % 2 == 0 else 0.42) * math.sin(math.pi * i / 5), r * 1.5 * (1 + (1 if i % 2 == 0 else 0.42) * math.cos(math.pi * i / 5))] for i in range(10)]
                parts.append(prism(star, 0.014, x, y, 0.1, GOLD, turn=[-8, 0, 0]))
            else:
                parts += [cyl(r * 1.8, 0.02, x, y + r * 0.9, 0.12, "#c9cdd2 r0.4 m0.7", turn=[82, 0, 0])]
            x += r * 2 + 0.05
    parts += [cyl(0.14, 0.7, -0.5, 1.5, 0.17, CANVASY, turn=[0, 0, 90]), cyl(0.12, 0.6, 0.35, 1.48, 0.12, "#4d6f8a r0.9", turn=[0, 0, 90]), b(0.3, 0.2, 0.24, 0.7, 1.695, 0.17, OLD)]
    return parts


def swag(long, fall=0.7, mat=CRIMSON):
    """Cloth thrown over a beam and tied up in scallops."""
    parts, n = [], max(round(long / 1.5), 1)
    for i in range(n):
        x0 = -long / 2 + long * i / n
        for k in range(5):
            d = fall * (0.35 + 0.16 * k)
            parts.append(tube([[x0 + long / n * t, -d * math.sin(math.pi * t) ** 0.8, 0.03 * math.sin(k * 2) + 0.02 * k] for t in [j / 12 for j in range(13)]], 0.075 - 0.006 * k, mat, sides=7))
    for i in range(n + 1):
        parts.append(b(0.12, fall * 1.1, 0.07, -long / 2 + long * i / n, -fall * 1.05, 0.04, mat, r=0.03))
    return parts


def round_floor():
    """The hours painted on the boards under the firmament, worn by feet."""
    blue, pale = "#36435a r0.9", "#a89a78 r0.9"
    parts = [lathe([[3.3, 0], [3.3, 0.004], [2.62, 0.004], [2.62, 0]], 0, 0, 0, blue, sides=64), *[lathe([[r + 0.03, 0], [r + 0.03, 0.007], [r, 0.007], [r, 0]], 0, 0, 0, pale, sides=64) for r in (2.62, 3.27)]]
    for i in range(24):
        a = 2 * math.pi * i / 24
        parts.append(b(0.03, 0.003, 0.56 if i % 6 == 0 else 0.3 if i % 2 == 0 else 0.14, 2.95 * math.sin(a), 0.004, 2.95 * math.cos(a), pale, turn=[0, math.degrees(a), 0]))
    for a, long in ((0, 1.1), (90, 0.6), (180, 0.6), (270, 0.6)): # The points of the compass, the longest to the north.
        r = math.radians(a)
        parts.append(prism([[-0.14, 0], [0.14, 0], [0, long]], 0.006, -math.sin(r) * (1.3 + long / 2), 0.003 - long / 2, -math.cos(r) * (1.3 + long / 2), pale, turn=[-90, a, 0]))
    return parts


PROPS = {
    "rome_heavens_rolls": prop(rolls()), "rome_heavens_shelf": prop(shelf()), "rome_heavens_swag": prop(swag(4.6)), "rome_heavens_swag_grey": prop(swag(6.0, 0.55, CANVAS)), "rome_heavens_round": prop(round_floor()),
    "rome_heavens_studs_w": prop(studs(29.6)), "rome_heavens_studs_n": prop(studs(11.6)), "rome_heavens_studs_core": prop(studs(6.2)),
    "rome_heavens_pallet": prop([s(0.95, 0.1, 2.0, 0, 0, 0, PLANK, r=0.01), b(0.86, 0.14, 1.9, 0, 0.1, 0, CANVASY, r=0.05), b(0.6, 0.12, 0.34, 0, 0.23, 0.72, CANVAS, r=0.05), b(0.84, 0.03, 1.0, 0, 0.235, -0.35, "#4a5a63 r0.95", r=0.012), *[b(0.86, 0.012, 0.03, 0, 0.262, -0.8 + 0.12 * i, "#8a9aa0 r0.95") for i in range(3)]], script="rome/heavens_pallet"),
    "rome_heavens_dome": prop(firmament(), script="rome/heavens_dome"), "rome_heavens_lantern": prop(lantern(), script="rome/heavens_lantern"), "rome_heavens_winch": prop(windlass(), script="rome/heavens_winch"),
    "rome_heavens_run": prop(trough(), script="rome/heavens_run"), "rome_heavens_wind": prop(wind_frame(), script="rome/heavens_wind"), "rome_heavens_rain": prop(rain_frame(), script="rome/heavens_rain"),
    "rome_heavens_sheet": prop(sheet_frame(), script="rome/heavens_sheet"), "rome_heavens_lightning": prop(flash_box(), script="rome/heavens_lightning"), "rome_heavens_fog": prop(fog_pot(), script="rome/heavens_fog"),
    "rome_heavens_desk": prop(desk(), script="rome/heavens_desk"), "rome_heavens_trap": prop(trap(), script="rome/heavens_trap"), "rome_heavens_sun": prop(hills(), script="rome/heavens_sun"),
    "rome_heavens_moon_box": prop(moon_box(), script="rome/heavens_moon_box"), "rome_heavens_comet": prop(post(2.3) + [tube([[0, 1.66, 0.07], [0, 1.68, 0.17]], 0.012, IRON), tube([[0, 2.25, 0.16], [0, 5.1, 0.16]], 0.006, ROPE)], script="rome/heavens_comet"),
    "rome_heavens_trumpet": prop([s(0.3, 0.05, 0.3, 0, 0, 0, OLD, r=0.01), cyl(0.04, 0.95, 0, 0.05, 0, IRON), tube([[0, 0.98, -0.07], [0, 0.95, 0], [0, 0.98, 0.07]], 0.012, IRON), hit(0.2, 0.95, 0.2, 0, 0, 0)], script="rome/heavens_trumpet"),
    "rome_heavens_bench": prop(bench(), script="rome/heavens_bench", models=[model("handsaw_wood", 0.45, 0.895, -0.18, 95, turn=[0, 95, 90]), model("wooden_hammer_01", -0.75, 0.885, -0.14, turn=[90, 30, 0])]),
    "rome_heavens_supper": prop(supper(), script="rome/heavens_supper", merge=True),
    "rome_heavens_nest": prop(nest(), script="rome/heavens_nest"),
    "rome_heavens_hoist": prop([s(1.2, 0.09, 1.0, 0, 0, 0, PLANK), hit(0.9, 1.1, 0.7, 0, 0, -0.05), *[tube([[x, 5.12, z], [-0.95, 5.05, -0.3]], 0.009, ROPE) for x in (-0.44, 0.44) for z in (-0.34, 0.34)]], script="rome/heavens_hoist"),
    "rome_heavens_drop": prop([s(0.1, 1.3, 0.1, 3.0, 0, -0.1, PLANK), b(0.5, 0.06, 0.4, 3.0, 0, -0.1, OLD), cyl(0.034, 0.36, 3.0, 0.95, 0, "#8a5a34 r0.5"), b(0.3, 0.09, 0.09, 3.0, 1.06, -0.06, PLANK),
                               tube([[3.0 + 0.07 * math.cos(a), 0.78 + 0.1 * math.sin(a), 0.03] for a in [2 * math.pi * k / 14 for k in range(15)]], 0.022, ROPE, sides=5)], script="rome/heavens_drop"),
    "rome_heavens_flats": prop(flats()), "rome_heavens_truss_w": prop(truss(11.7)), "rome_heavens_truss_m": prop(truss(15.7)), "rome_heavens_walk": prop(walk(11.0)), "rome_heavens_bags": prop(sandbags(9)),
    "rome_heavens_post": prop([s(0.3, 5.2, 0.3, 0, 0, 0, TIMBER), b(0.42, 0.16, 0.42, 0, 0, 0, TIMBER), *[bar([0, 3.5, z * 0.1], [0, 4.55, z * 1.1], 0.13, 0.15, TIMBER) for z in (-1, 1)]]),
    "rome_heavens_lamp": prop(lamp_(), script="rome/rome_flame"),
    "rome_heavens_purlins": prop([b(0.14, 0.16, 13.4, x, 5.04, 0, TIMBER) for x in (-6, -3, 3, 6)]), "rome_heavens_purlins_w": prop([b(0.14, 0.16, 17.6, x, 5.04, 0, TIMBER) for x in (-4.5, -1.5, 1.5, 4.5)]),
    "rome_heavens_baskets": prop([hit(0.75, 0.5, 0.5, 0, 0, 0), *[tube([[0.22 + 0.15 * math.cos(a), 0.03 + 0.008 * a, 0.18 + 0.15 * math.sin(a)] for a in [0.5 * i for i in range(40)]], 0.016, ROPE, sides=5)]], models=[model("wooden_crate_01", 0, 0, -0.05, 8)]),
    "rome_heavens_stool": prop([cyl(0.34, 0.05, 0, 0.44, 0, WOOD), *[bar([0.17 * math.cos(a), 0, 0.17 * math.sin(a)], [0.09 * math.cos(a), 0.44, 0.09 * math.sin(a)], 0.035, 0.035, WOOD) for a in (0.5, 2.6, 4.7)], hit(0.32, 0.45, 0.32, 0, 0, 0)], seats=[{"at": [0, 0.49, 0], "size": [0.36, 0.1, 0.36]}]),
    "rome_heavens_shawl": prop([cyl(0.34, 0.05, 0, 0.44, 0, WOOD), *[bar([0.17 * math.cos(a), 0, 0.17 * math.sin(a)], [0.09 * math.cos(a), 0.44, 0.09 * math.sin(a)], 0.035, 0.035, WOOD) for a in (0.5, 2.6, 4.7)], hit(0.32, 0.45, 0.32, 0, 0, 0),
                                *thing("shawl", 0, 0.49, 0)], seats=[{"at": [0, 0.505, 0], "size": [0.36, 0.1, 0.36]}]),
}


def place():
    cx, cz = DOME
    lamps = [(6.2, 3.6, 2.7), (-5.8, 3.4, 2.7), (-3.2, 7.6, 2.9), (3.2, 7.4, 2.9), (0, 12.6, 3.0), (-5.0, 11.8, 2.8), (4.7, 11.5, 2.8), (-9.6, 4.6, 2.9), (-16.2, 9.6, 2.6), (-18.4, 12.6, 2.3), (-10.8, 11.0, 2.9), (-18.2, 0.6, 2.8), (-13.2, -1.7, 2.7), (-10.6, -1.2, 2.7)]
    props = [
        P("heavens_dome", "rome_heavens_dome", cx, cz), P("heavens_lantern", "rome_heavens_lantern", cx, cz), P("heavens_winch", "rome_heavens_winch", -10.4, -2.4), P("heavens_moon_box", "rome_heavens_moon_box", -15.9, -2.5), P("heavens_comet", "rome_heavens_comet", -13.2, -2.6), P("heavens_hoist", "rome_heavens_hoist", -17.3, -6.2, 180),
        P("heavens_run", "rome_heavens_run", 0, 8), P("heavens_desk", "rome_heavens_desk", 0, 7.2, 180), P("heavens_wind", "rome_heavens_wind", 3.9, 9.7, 180), P("heavens_rain", "rome_heavens_rain", 2.2, 12.4, 180), P("heavens_sheet", "rome_heavens_sheet", -2.3, 12.3, 180), P("heavens_lightning", "rome_heavens_lightning", -4.3, 10.6, 180),
        P("heavens_fog", "rome_heavens_fog", -5.6, 7.6), P("heavens_trap", "rome_heavens_trap", 0, 10.2), P("heavens_trumpet", "rome_heavens_trumpet", 1.15, 10.5, 150), P("heavens_shawl", "rome_heavens_shawl", -1.25, 10.6, 60),
        P("heavens_sun", "rome_heavens_sun", -19.717, 1.2, 90), P("heavens_bench", "rome_heavens_bench", -15.6, 9.2), P("heavens_supper", "rome_heavens_supper", -18.6, 13.9, 180), P("heavens_supper_stool", "rome_heavens_stool", -18.5, 12.9), P("heavens_nest", "rome_heavens_nest", -19.55, 11.2, 0, 2.35), P("heavens_flats", "rome_heavens_flats", -19.8, 6.7, 90),
        P("heavens_skyline", "rome_heavens_drop", -14.0, 4.2, picture="skyline"), P("heavens_sea", "rome_heavens_drop", -14.0, 6.6, picture="sea", called="the Tiber", down=False), P("heavens_wood", "rome_heavens_drop", -12.6, 14.5, 180, picture="wood", called="the wood"),
        P("heavens_truss_w", "rome_heavens_truss_w", -14, -1.9, rep=(1, 5, 0, 3.75)), P("heavens_truss_m", "rome_heavens_truss_m", 0, 3.3, rep=(1, 4, 0, 3.6)), P("heavens_purlins", "rome_heavens_purlins", 0, 8.15), P("heavens_purlins_w", "rome_heavens_purlins_w", -14, 5.9), P("heavens_walk", "rome_heavens_walk", -14, 1.0, y=3.5), P("heavens_post", "rome_heavens_post", -8, 9.0),
        P("heavens_bags", "rome_heavens_bags", -5.6, 1.62), P("heavens_bags_w", "rome_heavens_bags", -8.32, -1.7, -90), P("heavens_crate", "rome_heavens_baskets", 7.1, 5.7, -90), P("heavens_crate_w", "rome_heavens_baskets", -9.0, 14.2, 160),
        P("heavens_studs_west", "rome_heavens_studs_w", -19.85, 0, 90), P("heavens_studs_north", "rome_heavens_studs_n", -14, -14.85), P("heavens_studs_south", "rome_heavens_studs_n", -14, 14.85, 180), P("heavens_studs_core_w", "rome_heavens_studs_core", -4.8, 1.4), P("heavens_studs_core_e", "rome_heavens_studs_core", 4.8, 1.4), P("heavens_studs_side", "rome_heavens_studs_core", -8.1, -1.9, -90),
        P("heavens_rolls", "rome_heavens_rolls", 5.4, 1.52), P("heavens_shelf", "rome_heavens_shelf", 7.86, 7.4, -90), P("heavens_shelf_w", "rome_heavens_shelf", -10.0, -14.72), P("heavens_rolls_n", "rome_heavens_rolls", -15.6, -14.72), P("heavens_shelf_bench", "rome_heavens_shelf", -19.72, -9.6, 90), P("heavens_rolls_w", "rome_heavens_rolls", -19.72, -3.0, 90),
        P("heavens_swag", "rome_heavens_swag", -4.4, 3.45, y=4.5), P("heavens_swag_e", "rome_heavens_swag", 4.4, 3.45, y=4.5), P("heavens_swag_g", "rome_heavens_swag_grey", -14, 9.5, y=4.5), P("heavens_round", "rome_heavens_round", cx, cz), P("heavens_pallet", "rome_heavens_pallet", -11.6, -11.6),
        *[P(f"heavens_lamp_{i}", "rome_heavens_lamp", x, z, y=y, at=[0, 0.07, 0], height=0.1, usable=False, energy=0.0) for i, (x, z, y) in enumerate(lamps)],
    ]
    note = lambda id, x, z, yaw, y, standing=True: P(f"heavens_{id}_paper", "document", x, z, yaw, y, text=f"rome_heavens/{id}", **({"standing": True} if standing else {}))
    notes = [note("rules", 2.6, 1.44, 0, 1.55), note("cue_sheet", -2.6, 1.44, 0, 1.55), note("weather_log", -9.55, -2.33, 0, 1.45), note("tenants", -19.7, 12.3, 90, 1.5), note("supper", -18.95, 13.75, 170, 0.746, False), note("crowd", -0.95, 11.25, -20, 0.006, False),
             note("pole", -12.6, -8.93, 0, 0.96), P("heavens_pole_stand", "rome_heavens_easel", -12.6, -9.0), note("find", -11.95, -2.53, 0, 0.96), P("heavens_find_stand", "rome_heavens_easel", -11.95, -2.6)]
    lights = [glow(f"heavens_glow_{i}", x, z, y + 0.1, 0.8 if x > -9 or z > 0 else 0.4, 5.5 if x > -9 or z > 0 else 4.0, WARM) for i, (x, z, y) in enumerate(lamps)]
    dress = [Lt("heavens_window", 0, 14.2, 1.9, (0.2, 0.2), 0.5, 6, DUSK, panel=False), Lt("heavens_coals", -5.6, 7.6, 0.5, (0.2, 0.2), 0.35, 2.6, "#ff7a3a", panel=False)]
    return {"rooms": on(S, room("heavens_west", [-20, -15, -8, 15], TIMBER, TIMBER, 5.2), room("heavens_middle", [-8, 1.3, 8, 15], TIMBER, TIMBER, 5.2)), "props": on(S, *props, *notes), "lights": [q if "storey" in q else {**q, "storey": S} for q in lights] + on(S, *dress)}


PROPS["rome_heavens_easel"] = prop([*[bar([x, 0, 0.12], [x * 0.3, 1.5, -0.03], 0.035, 0.035, PLANK) for x in (-0.22, 0.22)], bar([0, 0, -0.35], [0, 1.45, -0.06], 0.035, 0.035, PLANK), b(0.36, 0.03, 0.06, 0, 0.78, 0.07, PLANK), hit(0.4, 1.3, 0.3, 0, 0, -0.08)])

(R / "data/julius_caesar").mkdir(exist_ok=True)
(R / "data/julius_caesar/heavens_run.json").write_text(json.dumps({"points": RUN, "drops": DROPS, "lift": LIFT, "pull": PULL}, indent=1) + "\n")

V = lambda name, x, z, yaw, pitch=0, y=1.67, **k: {"name": name, "level": 34, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
USE = lambda name, node: {"name": name, "level": 34, "at": [0, 1.67, 3], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True}
VIEWS = [
    V("arrival", 0, 2.2, 180, 5), V("machines", -6.8, 4.2, 215, 4), V("machines_back", 5.6, 14.3, 40, 8), V("west", -8.6, 7.6, 80, 4), V("west_south", -9.0, 0.6, 140, 6), V("dome_far", -12.0, 1.8, 10, 10), V("dome_in", -14, -6.4, 0, 38), V("dome_low", -10.6, -12.6, 140, 25),
    V("bench", -15.2, 10.6, 10, -22), V("supper", -17.6, 12.9, 135, -18), V("pallet_up", -11.6, -11.05, 0, 48, y=0.42), V("shelves", 5.4, 4.4, -60, 0), V("flash", -4.2, 8.9, 185, -6), V("wind", 3.6, 7.9, 180, -8), V("rain", 1.0, 10.9, 210, -6), V("run_end", 3.2, 11.6, 215, -8), V("bags", -3.6, 4.4, 0, 6), V("nest", -18.4, 9.6, 120, 14),
    USE("desk", "HeavensDesk"), USE("star", "HeavensLantern"), USE("winch", "HeavensWinch"), USE("sun", "HeavensSun"), USE("trap", "HeavensTrap"),
]
