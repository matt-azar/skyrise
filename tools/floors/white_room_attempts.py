"""Three earlier tries at the same room, west of the passage, and the way to the dark slab.

One is gray blocks with paper tags. Two is right but far too large. Three is right but the
other way up. Two and three are put together by scripts from the suite's own furniture, so
they follow any change to it.
"""
from floor_kit import *
from white_room_shell import GOLD, WHITE, QUILT, LINEN

G = "#8f9295 r0.95"
A = "white_room/attempts_"
PAGE = "#ece9df r0.9"


def g(w, h, d, x=0, y=0, z=0, **k):
    return s(w, h, d, x, y, z, G, **k)


def block(*boxes, seats=None):
    more = {"seats": seats} if seats else {}
    return prop(list(boxes), script=A + "block", merge=len(boxes) > 1, **more)


def stand(high=1.36):
    """A thin post that holds one page up to be read."""
    return [lathe([[0, 0], [0.13, 0], [0.13, 0.008], [0.02, 0.016], [0, 0.016]], 0, 0, 0, "#1c1e20 r0.5"), cyl(0.014, high, 0, 0.01, -0.02, "#1c1e20 r0.5"),
            b(0.3, 0.38, 0.008, 0, high - 0.33, -0.012, "#1c1e20 r0.5"), hit(0.2, high, 0.1, 0, 0, -0.02)]


def cornice(long):
    """A molding as it runs along the top of a wall. Its origin is on the ceiling's
    edge, and it hangs down and stands out toward +Z."""
    out = lambda deep, high, y, mat=WHITE: b(long, high, deep, 0, -y - high, deep / 2, mat)
    parts = [out(0.2, 0.03, 0), out(0.17, 0.035, 0.03), out(0.12, 0.05, 0.065), out(0.07, 0.03, 0.115), out(0.076, 0.008, 0.145, GOLD), out(0.045, 0.05, 0.153), out(0.02, 0.05, 0.203)]
    count = max(2, round(long / 0.16))
    for i in range(count): # A row of blocks under the shelf, as on a real one.
        parts.append(b(0.06, 0.03, 0.05, -long / 2 + (i + 0.5) * long / count, -0.095, 0.14, WHITE))
    return parts + [hit(long, 0.22, 0.15, 0, -0.22, 0.075)]


def rose():
    """The ornament round the root of the chandelier. It hangs from y = 0."""
    ringed = lambda r, d, h, mat: lathe([[r, h], [r + d * 0.2, h * 0.2], [r + d * 0.5, 0], [r + d * 0.8, h * 0.2], [r + d, h]], 0, -h, 0, mat, sides=48)
    parts = [ringed(0.78, 0.09, 0.05, WHITE), ringed(0.72, 0.02, 0.022, GOLD), ringed(0.3, 0.05, 0.04, WHITE)]
    for i in range(12):
        a = math.pi * i / 6
        parts.append(b(0.15, 0.05, 0.36, math.sin(a) * 0.53, -0.025, math.cos(a) * 0.53, WHITE, turn=[0, math.degrees(a), 0], shape="sphere", sides=12))
        parts.append(b(0.06, 0.05, 0.2, math.sin(a + 0.26) * 0.62, -0.025, math.cos(a + 0.26) * 0.62, WHITE, turn=[0, math.degrees(a + 0.26), 0], shape="sphere", sides=10))
        parts.append(sph(0.03, 0.03, 0.03, math.sin(a + 0.26) * 0.49, -0.03, math.cos(a + 0.26) * 0.49, GOLD, sides=8))
    return parts


CRYSTAL = "#dfeaee r0.06 g0.12"


def chandelier():
    """Hangs from y = 0 to about -1.0. The flames are made by the script."""
    parts = [cyl(0.02, 0.3, 0, -0.3, 0, GOLD), lathe([[0, 0], [0.09, 0], [0.07, 0.03], [0.02, 0.06], [0, 0.06]], 0, -0.06, 0, GOLD),
             lathe([[0, 0], [0.03, 0.01], [0.06, 0.06], [0.035, 0.12], [0.022, 0.2], [0.05, 0.27], [0.03, 0.33], [0.012, 0.36], [0, 0.36]], 0, -0.72, 0, GOLD, sides=20),
             lathe([[0.1, 0], [0.13, 0.012], [0.1, 0.024]], 0, -0.31, 0, GOLD, sides=24),
             lathe([[0.2, 0], [0.225, 0.012], [0.2, 0.024]], 0, -0.71, 0, GOLD, sides=32)]
    for i in range(8):
        a = math.pi * i / 4
        sa, ca = math.sin(a), math.cos(a)
        arm = [[0.03, -0.64], [0.14, -0.72], [0.28, -0.75], [0.42, -0.71], [0.5, -0.62], [0.5, -0.57]]
        parts.append({**tube([[p[0] * sa, p[1] + 0.8, p[0] * ca] for p in arm], 0.008, GOLD, 0, -0.8, 0, sides=6)})
        parts += [lathe([[0, 0], [0.02, 0], [0.045, 0.02], [0.042, 0.024], [0, 0.012]], 0.5 * sa, -0.575, 0.5 * ca, GOLD, sides=12), cyl(0.02, 0.1, 0.5 * sa, -0.56, 0.5 * ca, LINEN)]
        for k in range(1, 12): # A string of beads from the crown to each arm.
            t = k / 12
            r = 0.12 + (0.47 - 0.12) * t
            y = -0.3 - 0.27 * t - 0.12 * math.sin(math.pi * t)
            size = 0.016 + 0.012 * math.sin(math.pi * t)
            parts.append(sph(size, size, size, r * sa, y - size / 2, r * ca, CRYSTAL, sides=6))
        for r, y, long in ((0.5, -0.63, 0.085), (0.36, -0.75, 0.075), (0.21, -0.73, 0.1)): # Drops.
            for turn in ((0,) if r > 0.4 else (0, math.pi / 8)):
                x, z = r * math.sin(a + turn), r * math.cos(a + turn)
                parts.append(lathe([[0, 0], [0.013, 0.02], [0.008, long * 0.7], [0, long]], x, y - long, z, CRYSTAL, sides=6))
        b2 = a + math.pi / 8
        for k in range(1, 10): # And one from arm to arm.
            t = k / 10
            x = 0.49 * (sa * (1 - t) + math.sin(a + math.pi / 4) * t)
            z = 0.49 * (ca * (1 - t) + math.cos(a + math.pi / 4) * t)
            parts.append(sph(0.017, 0.017, 0.017, x, -0.6 - 0.085 * math.sin(math.pi * t), z, CRYSTAL, sides=6))
    for k in range(3):
        r = 0.16 - k * 0.05
        for i in range(12 - 3 * k):
            a = 2 * math.pi * i / (12 - 3 * k)
            parts.append(lathe([[0, 0], [0.012, 0.018], [0.007, 0.06], [0, 0.08]], r * math.sin(a), -0.82 - k * 0.045, r * math.cos(a), CRYSTAL, sides=6))
    return parts + [hit(0.7, 0.8, 0.7, 0, -0.8, 0)]


def vase():
    """A white vase of flowers that never opened quite right."""
    parts = [lathe([[0, 0], [0.05, 0], [0.052, 0.012], [0.03, 0.03], [0.07, 0.11], [0.082, 0.17], [0.06, 0.23], [0.04, 0.26], [0.055, 0.29], [0.05, 0.29], [0.034, 0.262], [0, 0.262]], 0, 0, 0, "#f0f1ee r0.2", sides=28),
             lathe([[0.053, 0], [0.057, 0.004], [0.053, 0.008]], 0, 0.284, 0, GOLD), lathe([[0.083, 0], [0.086, 0.004], [0.083, 0.008]], 0, 0.166, 0, GOLD)]
    for i in range(13):
        a = i * 2.399963
        r = 0.035 + 0.145 * math.sqrt(i / 13)
        top = 0.66 - 0.2 * (i / 13) ** 1.2 + 0.03 * math.sin(i * 5)
        x, z = r * math.sin(a), r * math.cos(a)
        parts.append(tube([[0, 0, 0], [x * 0.35, (top - 0.27) * 0.6, z * 0.35], [x, top - 0.27, z]], 0.003, "#6b8a5a r0.8", 0, 0.27, 0, sides=5))
        size = 0.058 + 0.016 * math.sin(i * 7)
        color = ["#f2efe6 r0.8", "#efd9d3 r0.8", "#f2efe6 r0.8", "#dfe3cf r0.8"][i % 4]
        for k in range(5): # Petals round a middle.
            p = a + k * 2 * math.pi / 5
            parts.append(sph(size * 0.72, size * 0.5, size * 0.72, x + math.sin(p) * size * 0.4, top - size * 0.2, z + math.cos(p) * size * 0.4, color, sides=8))
        parts.append(sph(size * 0.42, size * 0.4, size * 0.42, x, top + size * 0.02, z, "#d9bf74 r0.8", sides=8))
        if i % 2:
            parts.append(b(0.035, 0.006, 0.11, x * 0.75, 0.27 + (top - 0.27) * 0.55, z * 0.75, "#6b8a5a r0.8", turn=[25, math.degrees(a), 0], shape="sphere", sides=8))
    return parts


def dinner():
    """What lies still on the laid table. It is laid from the side at -Z."""
    china, silver = "#f1f2ee r0.18", "#c9ccca r0.25 m1"
    z0 = -0.36
    parts = [lathe([[0, 0], [0.075, 0], [0.09, 0.008], [0.138, 0.018], [0.138, 0.021], [0.088, 0.012], [0, 0.006]], 0, 0, z0, china, sides=36),
             lathe([[0.128, 0], [0.133, 0.0015], [0.133, 0.003]], 0, 0.019, z0, GOLD, sides=36),
             b(0.075, 0.03, 0.055, 0.025, 0.012, z0 + 0.02, "#7a4a34 r0.7", r=0.013), *[sph(0.03, 0.026, 0.042, -0.05 + i * 0.022, 0.011, z0 - 0.025 - (i % 2) * 0.02, "#dcc78c r0.7", sides=8) for i in range(3)],
             *[sph(0.011, 0.011, 0.011, 0.02 + 0.013 * (i % 4), 0.011, z0 - 0.045 + 0.012 * (i // 4), "#6d8f4a r0.6", sides=6) for i in range(10)],
             lathe([[0, 0], [0.05, 0], [0.085, 0.012], [0.085, 0.014], [0.048, 0.006], [0, 0.004]], 0.27, 0, z0 + 0.13, china, sides=28), sph(0.075, 0.05, 0.06, 0.27, 0.006, z0 + 0.13, "#c08a4a r0.8", sides=12),
             b(0.1, 0.012, 0.16, 0.29, 0, z0 - 0.02, LINEN, r=0.004)]
    for x, kind in ((0.18, "fork"), (-0.18, "knife"), (-0.215, "spoon")):
        parts.append(b(0.008, 0.003, 0.12, x, 0.001, z0 - 0.04, silver, r=0.0014))
        if kind == "fork":
            parts += [b(0.022, 0.003, 0.02, x, 0.001, z0 + 0.03, silver, r=0.0014), *[b(0.0035, 0.003, 0.045, x + e * 0.0092, 0.001, z0 + 0.06, silver) for e in (-1, 0, 1)]]
        elif kind == "knife":
            parts.append(b(0.017, 0.003, 0.11, x, 0.001, z0 + 0.075, silver, r=0.0014))
        else:
            parts.append(sph(0.034, 0.008, 0.054, x, 0.0, z0 + 0.045, silver, sides=14))
    for x in (-0.22, 0.22): # Two candlesticks.
        parts += [lathe([[0, 0], [0.045, 0], [0.045, 0.008], [0.014, 0.02], [0.02, 0.05], [0.011, 0.07], [0.013, 0.16], [0.024, 0.175], [0.02, 0.18], [0, 0.18]], x, 0, 0.26, GOLD, sides=16), cyl(0.02, 0.15, x, 0.175, 0.26, LINEN)]
    return parts


TIMES = 2.45 # How much too large the second try is.
SEAT_TOP, BED_TOP = 0.47 * TIMES, 0.6 * TIMES
BOOKS = ["#5d4a3c r0.7", "#46594c r0.75", "#7a3f38 r0.75", "#3f4c5c r0.75", "#a08a5c r0.75", "#6f6a62 r0.75"]


def book(w, h, d, x, y, z, number, turn=0.0):
    """A closed book lying down, its spine toward +Z."""
    cover, a = BOOKS[number % len(BOOKS)], math.radians(turn)
    put = lambda ww, hh, dd, px, py, pz, mat, **k: b(ww, hh, dd, x + px * math.cos(a) + pz * math.sin(a), y + py, z - px * math.sin(a) + pz * math.cos(a), mat, turn=[0, turn, 0], **k)
    return [put(w, 0.018, d, 0, 0, 0, cover), put(w, 0.018, d, 0, h - 0.018, 0, cover), put(w, h, 0.02, 0, 0, d / 2 - 0.01, cover), put(w - 0.05, h - 0.036, d - 0.04, 0, 0.018, 0, PAGE),
            *[put(0.012, h + 0.003, 0.012, e * w * 0.32, -0.001, d / 2, GOLD) for e in (-1, 1)]]


def ramp(width, rise, run, z):
    """An unseen slope over some steps, down toward +Z from `rise` at `z`."""
    a = math.atan2(rise, run)
    long = math.hypot(rise, run)
    return b(width, 0.1, long, 0, rise / 2 - 0.05 * math.cos(a) - 0.05, z + run / 2 - 0.05 * math.sin(a), "none", solid=True, turn=[math.degrees(a), 0, 0])


def climb():
    """Books up the side of the giant chair, whose middle is the origin."""
    rise, steps, tread, z0 = SEAT_TOP + 0.32, 7, 0.33, 0.45
    up = rise / steps
    parts = [*book(0.98, 0.16, 0.86, 0, SEAT_TOP, 0, 1, 3), *book(0.94, 0.16, 0.84, 0.01, SEAT_TOP + 0.16, 0.01, 2, -2), hit(0.95, 0.32, 0.9, 0, SEAT_TOP, 0)]
    for i in range(steps):
        z = z0 + tread * (i + 0.5)
        tall = steps - i
        for k in range(tall): # Only the ends of the lower ones show.
            parts += book(0.86 + 0.05 * math.sin(i * 3 + k * 5), up, 0.42, 0.02 * math.sin(i + k * 4), k * up, z - 0.04, i * 2 + k, 2.5 * math.sin(i * 2.3 + k * 1.7))
        if tall > 1:
            parts.append(hit(0.84, (tall - 1) * up, tread, 0, 0, z))
    return parts + [ramp(0.9, rise, steps * tread, z0)]


def bed_steps():
    """The steps a grand bed had, for the giant one. They come down toward +Z."""
    steps, tread = 6, 0.38
    up = BED_TOP / steps
    parts = []
    for i in range(steps):
        z, top = tread * (i + 0.5), (steps - i) * up
        parts += [b(1.1, top - 0.05, tread, 0, 0, z, WHITE), b(1.12, 0.012, tread + 0.012, 0, top - 0.07, z, GOLD), b(1.06, 0.07, tread - 0.01, 0, top - 0.055, z, QUILT, r=0.03)]
        if i < steps - 1:
            parts.append(hit(1.1, top - up, tread, 0, 0, z))
    return parts + [ramp(1.1, BED_TOP, steps * tread, 0), hit(1.1, BED_TOP, 0.3, 0, 0, -0.15)] # And over the gap to the mattress.


def big_glass():
    t = TIMES
    bowl = [[0.004, 0], [0.034, 0], [0.034, 0.003], [0.006, 0.008], [0.004, 0.09], [0.012, 0.1], [0.033, 0.13], [0.036, 0.16], [0.03, 0.2], [0.028, 0.2], [0.034, 0.16], [0.031, 0.132], [0.01, 0.104], [0, 0.102]]
    wine = [[0, 0], [0.009, 0.003], [0.028, 0.026], [0.032, 0.045], [0, 0.045]]
    return [lathe([[p[0] * t, p[1] * t] for p in bowl], 0, 0, 0, "#e6eef0 r0.05 a0.32", sides=36), lathe([[p[0] * t, p[1] * t] for p in wine], 0, 0.105 * t, 0, "#5a1420 r0.1", sides=36)]


def big_pear():
    t = TIMES * 1.15
    out = [[0, 0.004], [0.018, 0], [0.034, 0.014], [0.039, 0.034], [0.034, 0.054], [0.022, 0.074], [0.016, 0.09], [0.008, 0.1], [0, 0.098]]
    return [lathe([[p[0] * t, p[1] * t] for p in out], 0, 0, 0, "#b9b45a r0.5", sides=28), sph(0.05 * t, 0.045 * t, 0.03 * t, 0.012 * t, 0.012 * t, 0.024 * t, "#c98f5a r0.55", sides=16),
            tube([[0, 0, 0], [0.004 * t, 0.012 * t, 0], [0.012 * t, 0.024 * t, 0]], 0.0022 * t, "#5a4530 r0.8", 0, 0.096 * t, 0)]


def big_spoon():
    t = TIMES
    silver = "#c9ccca r0.22 m1"
    return [sph(0.04 * t, 0.012 * t, 0.062 * t, 0, 0, 0.08 * t, silver, sides=28), tube([[0, 0.006 * t, 0.052 * t], [0, 0.014 * t, 0.03 * t], [0, 0.009 * t, -0.04 * t], [0, 0.005 * t, -0.1 * t]], 0.0042 * t, silver),
            sph(0.018 * t, 0.007 * t, 0.034 * t, 0, 0.002 * t, -0.105 * t, silver, sides=16)]


def wool():
    """A ball of wool, wound. Its origin is its middle."""
    r = 0.4
    parts = [b(2 * r - 0.03, 2 * r - 0.03, 2 * r - 0.03, 0, -r + 0.015, 0, "#9c5246 r0.95", shape="sphere", sides=28)]
    for i in range(26):
        u, v = i * 2.399963, math.acos(1 - 2 * (i + 0.5) / 26)
        n = [math.sin(v) * math.cos(u), math.cos(v), math.sin(v) * math.sin(u)]
        a = [n[2], 0, -n[0]]
        long = math.hypot(a[0], a[2]) or 1
        a = [c / long for c in a]
        c = [n[1] * a[2] - n[2] * a[1], n[2] * a[0] - n[0] * a[2], n[0] * a[1] - n[1] * a[0]]
        off = 0.1 * math.sin(i * 4.1)
        q = math.sqrt(r * r - off * off) - 0.012
        ring = [[off * n[j] + q * (a[j] * math.cos(k * math.pi / 14) + c[j] * math.sin(k * math.pi / 14)) for j in range(3)] for k in range(29)]
        parts.append(tube([[p[0], p[1] + r, p[2]] for p in ring], 0.018, ["#b4614f r0.95", "#a95848 r0.95"][i % 2], 0, -r, 0, sides=5))
    return parts


def die():
    """A die. Its origin is its middle: one is up, two is in front, three is to the right."""
    e = 0.42
    parts = [b(e, e, e, 0, -e / 2, 0, "#efeee6 r0.35", r=0.05)]
    spots = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, y) for y in (-1, 0, 1)] + [(1, y) for y in (-1, 0, 1)]}
    face = {1: lambda u, v, o: (u, o, v), 6: lambda u, v, o: (u, -o, v), 2: lambda u, v, o: (u, v, o), 5: lambda u, v, o: (u, v, -o), 3: lambda u, v, o: (o, u, v), 4: lambda u, v, o: (-o, u, v)}
    for number, marks in spots.items():
        for u, v in marks:
            x, y, z = face[number](u * 0.11, v * 0.11, e / 2 - 0.004)
            thin = [0.02 if abs(abs(c) - (e / 2 - 0.004)) < 0.001 else 0.075 for c in (x, y, z)]
            parts.append(sph(*thin, x, y - thin[1] / 2, z, "#22262a r0.5", sides=12))
    return parts


def floor_lights():
    """Two lines of small lights in the dark floor, from its doors to the slab. The
    origin is the middle of the room, at (-14, -12.5)."""
    parts = []
    for line in ([(5.5, 0.0), (0.45, -0.62)], [(-4.0, 2.0), (-0.45, -0.62)]):
        (x0, z0), (x1, z1) = line
        count = round(math.hypot(x1 - x0, z1 - z0) / 0.62)
        for i in range(count):
            x, z = x0 + (x1 - x0) * i / count, z0 + (z1 - z0) * i / count
            parts += [cyl(0.05, 0.004, x, 0, z, "#15181a r0.4 m1"), cyl(0.026, 0.006, x, 0, z, "#cfe4ff g3.5")]
    return parts


PALE, NIGHT = "#c4ccc0 r0.7", "#08090b r0.7"


def lining(long, mat, door_at=None):
    """A thin new face for a wall that has another room's paint. It faces +Z, and
    `door_at` is the middle of a door counted from its middle."""
    if door_at is None:
        return prop([b(long, 3.75, 0.008, 0, 0, 0.004, mat)], merge=False)
    left, right = door_at - 0.475, door_at + 0.475
    return prop([b(left + long / 2, 3.75, 0.008, (left - long / 2) / 2, 0, 0.004, mat), b(long / 2 - right, 3.75, 0.008, (right + long / 2) / 2, 0, 0.004, mat),
                 b(0.95, 1.65, 0.008, door_at, 2.1, 0.004, mat)], merge=False)


def panel(w, h):
    """A raised frame on a paneled wall. Its origin is its middle, on the wall."""
    parts = []
    for grow, wide, deep, mat in ((0, 0.045, 0.022, WHITE), (-0.05, 0.007, 0.014, GOLD)):
        a, c = w / 2 + grow, h / 2 + grow
        parts += [b(2 * a, wide, deep, 0, side * c - wide / 2, deep / 2, mat) for side in (-1, 1)]
        parts += [b(wide, 2 * c + wide, deep, side * a, -c - wide / 2, deep / 2, mat) for side in (-1, 1)]
    return parts


CHAIR = [g(0.48, 0.47, 0.46), g(0.48, 0.5, 0.08, 0, 0.47, -0.2)]
KINDS = {
    # One. Everything is a block, or a few.
    "wr_attempts_bed": block(g(2.0, 0.55, 2.1), g(2.16, 1.2, 0.1, 0, 0, -1.1), g(0.7, 0.14, 0.4, -0.45, 0.55, -0.75), g(0.7, 0.14, 0.4, 0.45, 0.55, -0.75)),
    "wr_attempts_table": block(g(1.24, 0.08, 1.24, 0, 0.66), g(0.42, 0.66, 0.42)),
    "wr_attempts_seat": block(*CHAIR, seats=[{"at": [0, 0.47, 0.03], "size": [0.5, 1.0, 0.5]}]),
    "wr_attempts_armseat": block(g(0.46, 0.43, 0.66), g(0.7, 0.95, 0.12, 0, 0, -0.33), g(0.12, 0.64, 0.6, -0.29, 0, 0.03), g(0.12, 0.64, 0.6, 0.29, 0, 0.03), seats=[{"at": [0, 0.43, 0.04], "size": [0.7, 1.0, 0.7]}]),
    "wr_attempts_sofa": block(g(1.7, 0.43, 0.66), g(1.98, 0.95, 0.12, 0, 0, -0.33), g(0.14, 0.64, 0.6, -0.92, 0, 0.03), g(0.14, 0.64, 0.6, 0.92, 0, 0.03), seats=[{"at": [x, 0.43, 0.04], "size": [0.62, 1.0, 0.7]} for x in (-0.56, 0, 0.56)]),
    "wr_attempts_small": block(g(0.5, 0.64, 0.4)),
    "wr_attempts_console": block(g(1.24, 0.12, 0.4, 0, 0.76), g(0.16, 0.76, 0.3, -0.5), g(0.16, 0.76, 0.3, 0.5)),
    "wr_attempts_tall": block(g(1.3, 2.3, 0.6)),
    "wr_attempts_vase": block(g(0.16, 0.26, 0.16), *[g(0.018, 0.3, 0.018, x, 0.26, z) for x, z in ((0, 0), (0.05, 0.04), (-0.05, 0.03))], *[g(0.09, 0.09, 0.09, x, y, z) for x, y, z in ((0, 0.56, -0.01), (0.07, 0.46, 0.05), (-0.08, 0.5, 0.04))]),
    "wr_attempts_phone": block(g(0.2, 0.09, 0.2), g(0.24, 0.05, 0.06, 0, 0.1)),
    "wr_attempts_picture": block(g(1.1, 0.8, 0.06, 0, 0, 0.03)),
    "wr_attempts_person": block(g(0.5, 0.7, 0.5), g(0.34, 0.62, 0.2, 0, 0.7), g(0.18, 0.2, 0.18, 0, 1.34)),
    "wr_attempts_lights": block(g(0.06, 0.4, 0.06, 0, -0.4), *[g(0.13, 0.13, 0.13, x * 0.27, -0.53 - 0.17 * ((x + z) % 2), z * 0.27) for x in (-1, 0, 1) for z in (-1, 0, 1)]),
    "wr_attempts_feet": block(g(0.09, 0.07, 0.25, -0.08), g(0.09, 0.07, 0.25, 0.08)),
    "wr_attempts_door": block(g(0.95, 2.1, 0.12), g(0.12, 0.05, 0.08, 0.36, 1.0, 0.1)),
    "wr_attempts_lampblock": prop([g(0.12, 0.3, 0.12)], script=A + "lamp_block", merge=False),
    "wr_attempts_food": prop([g(0.26, 0.02, 0.26)], script=A + "food", merge=False),
    "wr_attempts_maker": prop([g(0.9, 0.5, 0.62, 0, 0, 0)], script=A + "maker", merge=False),
    "wr_attempts_stand": prop(stand(), merge=True),
    # Two and three.
    "wr_attempts_giants": prop([], script=A + "giants"),
    "wr_attempts_climb": prop(climb(), merge=True), "wr_attempts_bed_steps": prop(bed_steps(), merge=True),
    "wr_attempts_big_glass": prop(big_glass(), merge=False), "wr_attempts_big_pear": prop(big_pear(), merge=True), "wr_attempts_big_spoon": prop(big_spoon(), merge=True),
    "wr_attempts_wool": prop(wool(), merge=True), "wr_attempts_die": prop(die(), merge=True),
    "wr_attempts_turned": prop([], script=A + "turned"),
    **{f"wr_attempts_cornice_{n}": prop(cornice(long), merge=True) for n, long in (("side", 11.8), ("long", 9.0), ("wide", 6.0), ("mid", 3.95), ("gap", 1.8), ("short", 0.95))},
    "wr_attempts_rose": prop(rose(), merge=True),
    "wr_attempts_chandelier": prop(chandelier(), merge=True),
    "wr_attempts_flowers": prop(vase(), merge=True),
    "wr_attempts_dinner": prop(dinner(), merge=True),
    **{f"wr_attempts_panel_{n}": prop(panel(w, h), merge=True) for n, w, h in (("wide", 2.2, 2.5), ("tall", 1.3, 2.5), ("slim", 0.6, 2.5))},
    "wr_attempts_lining_one_south": lining(9.1, G), "wr_attempts_lining_one_east": lining(10.75, G, -2.975), "wr_attempts_lining_one_west": lining(12.75, G, -0.525),
    "wr_attempts_lining_two_west": lining(12.75, PALE), "wr_attempts_lining_three_side": lining(11.8, PALE), "wr_attempts_lining_three_north": lining(11.75, PALE, -4.025),
    "wr_attempts_lining_dark": lining(11.75, NIGHT, 4.025),
    # The dark.
    "wr_attempts_floor_lights": prop(floor_lights(), merge=True),
    "wr_attempts_dark": prop([], script=A + "dark"),
}


def tag(text, say="", at=(0, 1.0, 0.4), yaw=0, **more):
    return {"tag": text, "say": say, "tag_at": list(at), "tag_yaw": yaw, **more}


PROPS = [
    P("attempts_lining_one_south", "wr_attempts_lining_one_south", -6.35, 14.85, yaw=180), P("attempts_lining_one_east", "wr_attempts_lining_one_east", -1.8, 9.475, yaw=-90),
    P("attempts_lining_one_west", "wr_attempts_lining_one_west", -10.9, 8.475, yaw=90), P("attempts_lining_two_west", "wr_attempts_lining_two_west", -19.85, 8.475, yaw=90),
    P("attempts_lining_three_west", "wr_attempts_lining_three_side", -19.85, -4, yaw=90), P("attempts_lining_three_east", "wr_attempts_lining_three_side", -8.1, -4, yaw=-90),
    P("attempts_lining_three_north", "wr_attempts_lining_three_north", -13.975, -9.9), P("attempts_lining_dark", "wr_attempts_lining_dark", -13.975, -10.1, yaw=180),
    P("attempts_stand_one", "wr_attempts_stand", -3.1, 8.5, yaw=145),
    P("attempts_label_one", "document", -3.1, 8.5, yaw=145, y=1.22, text="white_room_attempts/one", standing=True),
    P("attempts_bed", "wr_attempts_bed", -5.4, 13.68, yaw=180, **tag("BED?\nFor being\nput down on.", "It holds you up. That is all it does.", (0.75, 0.62, 1.07), acts="lie")),
    P("attempts_table", "wr_attempts_table", -7.2, 6.3, **tag("TABLE?\nFlat, held up.", "Solid all the way through.", (0.4, 0.62, 0.63))),
    P("attempts_chair", "wr_attempts_seat", -7.2, 5.3, **tag("CHAIR?\nA table with\none wall.", "", (0.27, 0.7, -0.2), 90)),
    P("attempts_plate", "wr_attempts_food", -7.2, 5.92, y=0.74),
    P("attempts_flowers_block", "wr_attempts_vase", -6.98, 6.55, y=0.74, **tag("PLANT?\nAlready dead\nwhen placed.\nThis is correct.", "Four of its corners are petals.", (0.09, 0.21, 0.085), 15)),
    P("attempts_armchair", "wr_attempts_armseat", -3.0, 11.6, yaw=-100, **tag("CHAIR, AGAIN?\nHas arms. Does\nnot use them.", "", (0.3, 0.7, 0.34))),
    P("attempts_sofa", "wr_attempts_sofa", -9.0, 14.4, yaw=180, **tag("LONG CHAIR?\nFor one very\nlong guest.", "", (-0.92, 0.7, 0.34))),
    P("attempts_side_west", "wr_attempts_small", -6.95, 14.62, yaw=180, **tag("BOX?\nKept near the\nhead. For fear?", "It does not open. It does not know it should.", (0.1, 0.5, 0.21))),
    P("attempts_side_east", "wr_attempts_small", -3.85, 14.62, yaw=180, **tag("BOX?\nThere are\nalways two.", "It does not open either.", (0.1, 0.5, 0.21))),
    P("attempts_lamp_west", "wr_attempts_lampblock", -6.95, 14.68, yaw=180, y=0.64),
    P("attempts_lamp_east", "wr_attempts_lampblock", -3.85, 14.68, yaw=180, y=0.64),
    P("attempts_console", "wr_attempts_console", -6.2, 4.32, **tag("TABLE?\nThis one is\nfor walls.", "A table that needs a wall.", (-0.3, 0.72, 0.21))),
    P("attempts_phone", "wr_attempts_phone", -6.2, 4.34, y=0.88, **tag("RINGS.\nThen someone\ntalks. We found\nno someone.", "There is nobody in it. You can tell by the weight.", (0.17, 0.02, 0.2), 0, acts="ring", prompt="Pick up the telephone")),
    P("attempts_wardrobe", "wr_attempts_tall", -10.55, 12.0, yaw=90, **tag("ROOM?\nToo small.\nClothes live in it.", "Knock, knock. It gives the matter some thought.", (0.45, 1.45, 0.31), prompt="Knock")),
    P("attempts_picture", "wr_attempts_picture", -9.2, 4.1, y=1.2, **tag("WINDOW?\nShows one place.\nNever the weather.", "It is a picture of gray, and very like.", (0.4, -0.05, 0.05), prompt="Look closely")),
    P("attempts_person", "wr_attempts_person", -10.4, 5.4, yaw=110, **tag("PERSON?\nHolds still.\nThis was easy.", "It has nothing to add.", (0.19, 1.25, 0.12), prompt="Say hello")),
    P("attempts_chandelier_block", "wr_attempts_lights", -6.4, 9.6, y=3.75, **tag("SUN?\nThey asked for\ntwenty small ones.", "", (0.1, -0.95, 0.38), 60)),
    P("attempts_feet", "wr_attempts_feet", -4.05, 13.3, yaw=170, **tag("FEET?\nSpare.", "They are about your size.", (0.02, 0.1, 0.17), prompt="Try them on")),
    P("attempts_door_block", "wr_attempts_door", -2.2, 4.62, yaw=-35, **tag("DOOR?\nWorks better\nin a wall.", "It opens onto the same room.", (0.3, 1.5, 0.07), prompt="Open the door")),
    P("attempts_maker", "wr_attempts_maker", -8.9, 10.55, yaw=20),
    # Two.
    P("attempts_stand_two", "wr_attempts_stand", -12.45, 10.35, yaw=134),
    P("attempts_label_two", "document", -12.45, 10.35, yaw=134, y=1.22, text="white_room_attempts/two", standing=True),
    P("attempts_giants", "wr_attempts_giants", -15.5, 8.5),
    # Three.
    P("attempts_stand_three", "wr_attempts_stand", -16.45, 0.85, yaw=52),
    P("attempts_label_three", "document", -16.45, 0.85, yaw=52, y=1.22, text="white_room_attempts/three", standing=True),
    P("attempts_turned", "wr_attempts_turned", -14, -4),
    P("attempts_dark", "wr_attempts_dark", -14, -12.5),
]
LIGHTS = [
    Lt("attempts_one", -8.7, 6.8, 3.2, e=0.5, r=8, c="#eef0f2", panel=False, rep=(2, 2, 4.6, 5.4)),
    Lt("attempts_one_low", -6.4, 9.5, 0.7, e=0.12, r=9, c="#eef0f2", panel=False),
    Lt("attempts_two_floor", -17.6, 4.6, 0.35, e=0.42, r=8, c="#e8f4ff", panel=False, rep=(2, 2, 4.4, 4.2)),
    Lt("attempts_two_ceiling", -15.5, 6.2, 3.3, e=0.3, r=8, c="#eef4ff", panel=False, rep=(1, 2, 0, 4.8)),
    Lt("attempts_three_floor", -17, -7, 3.4, e=0.42, r=8, c="#e8f4ff", panel=False, rep=(2, 2, 6, 6)),
    Lt("attempts_three_low", -14, -4, 0.6, e=0.3, r=8, c="#eef4ff", panel=False),
]
VIEWS = [
    ("attempts_near_tag", [-6.75, 1.2, 7.15], 12, -28, {}),
    ("attempts_near_maker", [-7.55, 1.67, 11.3], 355, -30, {}),
    ("attempts_near_notice", [-2.72, 1.45, 7.96], 145, -6, {}),
    ("attempts_near_table", [-12.4, 1.4, -0.6], 0, 45, {}),
    ("attempts_near_console", [-9.4, 1.6, -5.3], 285, 48, {}),
    ("attempts_near_plate", [-18.9, 1.75, -4], 90, 6, {}),
    ("attempts_near_seated", [-12.4, 1.2, -7.8], 180, -28, {}),
    ("attempts_one_from_door", [-2.4, 1.67, 7.2], 105, -8, {}),
    ("attempts_one_bed", [-6.6, 1.67, 10.4], 200, -14, {}),
    ("attempts_one_table", [-5.6, 1.6, 7.6], 55, -18, {}),
    ("attempts_one_maker", [-7.4, 1.67, 11.6], 65, -28, {}),
    ("attempts_two_from_door", [-11.7, 1.67, 9], 75, 4, {}),
    ("attempts_two_chair", [-12.6, 1.67, 3.6], 125, 2, {}),
    ("attempts_two_seated", [-15.6, 2.2, 5.2], 90, -14, {}),
    ("attempts_two_wall", [-13.4, 1.67, 7.6], 285, 6, {}),
    ("attempts_two_bed", [-13.2, 1.67, 7.8], 140, 0, {}),
    ("attempts_three_from_door", [-15, 1.67, 1.2], 340, 8, {}),
    ("attempts_three_middle", [-17.6, 1.67, -4], 280, 6, {}),
    ("attempts_three_table", [-13.6, 1.67, -0.4], 330, 32, {}),
    ("attempts_three_bush", [-14.6, 1.5, -5.6], 215, -25, {}),
    ("attempts_three_lever", [-18.4, 1.67, -4.5], 60, 0, {}),
    ("attempts_dark_from_office", [-8.6, 1.67, -12.5], 92, -10, {}),
    ("attempts_dark_from_three", [-18, 1.67, -10.6], 325, -8, {}),
    ("attempts_dark_floor", [-12.2, 1.3, -11.2], 40, -45, {}),
]
