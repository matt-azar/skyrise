"""The midway's rolling, dropping and fishing games: whack-a-gull, the penny pusher, the duck pond
and the claw on level 36, and roll-a-ball, the water race and the prize counter on level 37.

Only still parts are here. What moves is in game/props/pier/rolling_*.gd, which also says how big
things are: change both together.
"""
from pier_kit import *

BRASS, STEEL = "#a8874a r0.45 m0.6", "#8f8a7e r0.45 m0.7"
GLASS = "#8fa09e r0.04 a0.045"
BLACK = "#17130f r0.95"


def at_middle(part, x, y, z, *turn):
    """Moves a part so that its middle is here, turned about it."""
    part["at"] = [rn(x), rn(y - part["size"][1] / 2), rn(z)]
    if turn:
        part["turn"] = list(turn)
    return part


def frame(w, h, x, y, z, mat, thick=0.03, deep=0.03):
    """Four sticks round an opening whose lower middle is at x, y."""
    return [b(w + 2 * thick, thick, deep, x, y - thick, z, mat), b(w + 2 * thick, thick, deep, x, y + h, z, mat),
            b(thick, h, deep, x - w / 2 - thick / 2, y, z, mat), b(thick, h, deep, x + w / 2 + thick / 2, y, z, mat)]


def feet(w, d, mat=IRON):
    return [cyl(0.06, 0.08, x * (w / 2 - 0.08), 0, z * (d / 2 - 0.08), mat) for x in (-1, 1) for z in (-1, 1)]


def horn(x, y, z):
    """A tin loudspeaker."""
    return [lathe([[0.016, 0], [0.022, 0.05], [0.05, 0.12], [0.095, 0.16], [0.09, 0.158], [0.045, 0.115], [0.01, 0.05]], x, y, z, RUSTY["iron"], 16, turn=[80, 0, 0]),
            b(0.03, 0.07, 0.03, x, y - 0.01, z - 0.04, IRON)]


# --- Level 36

def gulls():
    tilt = 0.21
    c, sn = math.cos(tilt), math.sin(tilt)

    def deck(x, z, up=0.0): # A point on the slope of planks, as the script has it.
        return x, 0.9 + z * -sn + up * c, 0.02 + z * c + up * sn
    lean = math.degrees(tilt)
    parts = feet(1.5, 1.0) + [
        s(1.5, 0.66, 0.92, 0, 0.08, 0, WALL["teal"]), b(1.54, 0.07, 0.98, 0, 0.08, 0, NAVY, r=0.01),
        b(1.4, 0.5, 0.012, 0, 0.17, 0.462, WALL["cream"]), *frame(1.4, 0.5, 0, 0.17, 0.468, CORAL, 0.025, 0.016)]
    for i in range(9): # Planks, one of them newer than the rest.
        x = -0.66 + i * 0.165
        parts.append(at_middle(b(0.16, 0.035, 0.86, 0, 0, 0, "#b08a5e r0.9" if i == 6 else (WOOD, "pier_boards", "pier_boards")[i * 2 % 3]), *deck(x, 0, -0.0175), lean, 0, 0))
    for x in (-0.745, 0.745): # Cheeks.
        side = prism([[-0.48, 0], [0.48, 0], [0.48, 0.16], [0.4, 0.2], [-0.2, 0.36], [-0.48, 0.42]], 0.04, x, 0.72, 0, WALL["coral"], turn=[0, -90, 0])
        parts += [side, b(0.05, 0.03, 0.05, x, 0.72, 0.46, BRASS)]
    holes = [(-0.45, -0.18), (-0.15, -0.18), (0.15, -0.18), (0.45, -0.18), (-0.3, 0.12), (0, 0.12), (0.3, 0.12)]
    for x, z in holes:
        parts.append(at_middle(cyl(0.172, 0.004, 0, 0, 0, BLACK), *deck(x, z, 0.002), lean, 0, 0))
        parts.append(at_middle(lathe([[0.106, 0], [0.104, 0.01], [0.09, 0.019], [0.084, 0.014], [0.084, 0]], 0, 0, 0, TEAL if x else CORAL, 20), *deck(x, z, 0.009), lean, 0, 0))
        for a in (45, 135, 225, 315):
            parts.append(at_middle(sph(0.009, 0.006, 0.009, 0, 0, 0, STEEL, 6), *deck(x + 0.097 * math.cos(math.radians(a)), z + 0.097 * math.sin(math.radians(a)), 0.014)))
    parts += [b(1.5, 0.05, 0.05, 0, 0.785, 0.455, BRASS, r=0.02)]
    # The back: a board for the picture, a box of works, and the window of the score.
    parts += [s(1.5, 1.0, 0.14, 0, 1.02, -0.43, WALL["teal"]), b(1.46, 0.74, 0.03, 0, 1.25, -0.352, GOLD, r=0.008), b(1.58, 0.06, 0.24, 0, 2.02, -0.4, CREAM, r=0.012),
              b(0.3, 0.155, 0.016, 0, 1.118, -0.358, GOLD, r=0.006), b(0.24, 0.128, 0.02, 0, 1.131, -0.356, BLACK)]
    parts += [b(0.26, 0.05, 0.004, x, 1.17, -0.358, "#cfc0a0 r0.9") for x in (-0.42, 0.42)]
    parts += horn(0.62, 2.1, -0.36)
    # A ring to hang the mallet in, and tape round a split in the cheek.
    parts += [tube([[0, 0, 0], [0.05, 0, 0.0], [0.09, 0, 0.04], [0.05, 0, 0.08], [0, 0, 0.08]], 0.006, STEEL, 0.76, 0.8, 0.1), b(0.006, 0.05, 0.17, -0.768, 0.9, 0.12, "#b9ab86 r0.95", turn=[14, 0, 0])]
    parts += [hit(1.52, 0.95, 1.0, 0, 0, 0), hit(1.5, 1.2, 0.2, 0, 0.9, -0.42)]
    return prop(parts, script="pier/rolling_gulls")


def penny_pusher():
    w = 1.1
    parts = feet(w, 0.9) + [
        s(w, 0.44, 0.8, 0, 0.08, 0, WALL["coral"]), b(w + 0.04, 0.06, 0.86, 0, 0.08, 0, NAVY, r=0.01),
        # Under the glass: a hollow at the front for what is won.
        b(w, 0.4, 0.6, 0, 0.52, -0.1, WALL["coral"]), *[b(0.09, 0.42, 0.22, x, 0.52, 0.29, WALL["coral"]) for x in (-0.505, 0.505)],
        b(0.93, 0.1, 0.05, 0, 0.52, 0.42, CORAL, r=0.01), b(0.93, 0.02, 0.24, 0, 0.6, 0.3, "#6d3a36 r0.95"), b(0.93, 0.2, 0.014, 0, 0.74, 0.395, WALL["butter"]),
        b(0.95, 0.018, 0.03, 0, 0.735, 0.395, BRASS, r=0.006), b(0.17, 0.08, 0.02, -0.3, 1.31, -0.262, GOLD, r=0.005), b(0.13, 0.066, 0.02, -0.3, 1.317, -0.258, BLACK),
        # The bed, its brass lip, and the wall that the shelf slides under.
        b(0.82, 0.035, 0.42, 0, 0.92, -0.02, "#8f8878 r0.35 m0.75"), b(0.82, 0.04, 0.012, 0, 0.912, 0.195, BRASS),
        b(0.9, 0.5, 0.02, 0, 0.987, -0.275, WALL["navy"]), b(0.82, 0.012, 0.02, 0, 0.987, -0.265, STEEL),
        # Posts, roof and back.
        s(w, 1.02, 0.08, 0, 0.92, -0.36, WALL["coral"]), *[b(0.05, 0.74, 0.05, x, 0.92, 0.33, BRASS, r=0.01) for x in (-0.525, 0.525)],
        *[b(0.05, 0.72, 0.05, x, 0.92, -0.3, WALL["coral"]) for x in (-0.525, 0.525)],
        *[b(0.012, 0.09, 0.56, x, 0.955, -0.02, "#8f8878 r0.4 m0.7") for x in (-0.409, 0.409)],
        b(w + 0.04, 0.32, 0.7, 0, 1.63, -0.02, WALL["coral"]), b(w + 0.1, 0.05, 0.78, 0, 1.95, -0.02, CREAM, r=0.012), *frame(0.98, 0.265, 0, 1.6575, 0.345, GOLD, 0.02, 0.016),
        b(1.0, 0.012, 0.012, 0, 1.625, 0.32, "#ffcf8e g1.6"),
        b(1.0, 0.7, 0.006, 0, 0.95, 0.335, GLASS), *[b(0.006, 0.68, 0.6, x, 0.95, 0.0, GLASS) for x in (-0.53, 0.53)],
        # The ledge with the cup on it.
        b(0.19, 0.03, 0.15, 0.47, 0.87, 0.45, WOOD, r=0.01), prism([[-0.06, 0.1], [0.06, 0.1], [-0.06, 0]], 0.02, 0.47, 0.77, 0.44, GOLD, turn=[0, -90, 0]),
        lathe([[0.024, 0], [0.034, 0.07], [0.036, 0.07], [0.033, 0.064], [0.024, 0.004]], 0.47, 0.9, 0.45, "#c9bda0 r0.95", 16), b(0.05, 0.02, 0.002, 0.47, 0.925, 0.4835, CORAL),
    ]
    for row in range(5): # Pins that a coin rattles through.
        for i in range(9 if row % 2 else 8):
            x = (i - (4 if row % 2 else 3.5)) * 0.092
            parts.append(at_middle(cyl(0.006, 0.026, 0, 0, 0, BRASS), x, 1.085 + row * 0.066, -0.25, 90, 0, 0))
    parts += [b(0.005, 0.11, 0.003, 0.2, 1.2, 0.34, "#b9ab86 r0.95", turn=[0, 0, 32]), hit(w + 0.06, 2.0, 0.86, 0, 0, 0)]
    return prop(parts, script="pier/rolling_pennies")


def pond():
    straight, inner, outer = 0.45, 0.2, 0.65
    parts = []

    def around(radius, gap): # Points and headings along a stadium's outline.
        long = 4 * straight + 2 * math.pi * radius
        n = round(long / gap)
        for i in range(n):
            t, bend = long * i / n, math.pi * radius
            if t < 2 * straight:
                yield -straight + t, radius, 0
            elif t < 2 * straight + bend:
                a = (t - 2 * straight) / radius
                yield straight + radius * math.sin(a), radius * math.cos(a), math.degrees(a)
            elif t < 4 * straight + bend:
                yield straight - (t - 2 * straight - bend), -radius, 180
            else:
                a = math.pi + (t - 4 * straight - bend) / radius
                yield -straight + radius * math.sin(a), radius * math.cos(a), math.degrees(a)
    tints = (TEAL, WALL["teal"], WALL["teal"], TEAL)
    for i, (x, z, a) in enumerate(around(outer + 0.02, 0.107)): # Staves.
        tint = "#a08c6c r0.95" if i in (9, 30) else tints[(i * 7) % 4]
        parts.append(b(0.103, 0.66 + 0.006 * (i % 3), 0.035, x, 0.04, z, tint, turn=[0, rn(a), 0]))
    for y, r in ((0.16, 0.0065), (0.52, 0.0065)): # Hoops.
        for k in (-0.012, 0, 0.012):
            ring = [[x, 0, z] for x, z, _ in around(outer + 0.041, 0.09)]
            parts.append(tube(ring + ring[:1], r, IRON, 0, y + k, 0, 6))
    rim = [[x, 0, z] for x, z, _ in around(outer + 0.02, 0.07)]
    parts += [tube(rim + rim[:1], 0.03, CREAM, 0, 0.72, 0, 10), b(2 * straight, 0.03, 2 * outer, 0, 0.56, 0, DARK), *[cyl(2 * outer, 0.03, x, 0.56, 0, DARK) for x in (-straight, straight)]]
    for i, (x, z, a) in enumerate(around(inner, 0.095)): # The island, planked over.
        parts.append(b(0.092, 0.2, 0.025, x, 0.56, z, tints[(i * 3) % 4], turn=[0, rn(a), 0]))
    parts += [b(2 * straight, 0.02, 2 * inner + 0.03, 0, 0.75, 0, CORAL), *[cyl(2 * inner + 0.03, 0.02, x, 0.75, 0, CORAL) for x in (-straight, straight)]]
    rim = [[x, 0, z] for x, z, _ in around(inner + 0.012, 0.07)]
    parts.append(tube(rim + rim[:1], 0.014, BRASS, 0, 0.768, 0, 8))
    # Reeds and a small lighthouse on the island.
    parts += [lathe([[0.085, 0], [0.07, 0.06], [0.05, 0.27], [0.062, 0.275], [0.062, 0.29], [0, 0.29]], -0.42, 0.77, 0, "#cfc0a0 r0.85", 18), *[lathe([[0.0745 - 0.01 * i, 0], [0.0675 - 0.01 * i, 0.05]], -0.42, 0.825 + i * 0.1, 0, CORAL, 18) for i in range(2)],
              cyl(0.05, 0.05, -0.42, 1.06, 0, "#ffd9a0 g1.6"), lathe([[0.045, 0], [0.012, 0.045], [0, 0.05]], -0.42, 1.11, 0, CORAL, 14)]
    parts += [tube([[0, 0, 0], [0.012 * math.sin(i), 0.15 + 0.02 * (i % 4), 0.01], [0.04 * math.sin(i * 2.2), 0.26 + 0.03 * (i % 3), 0.03 * math.cos(i * 1.7)]], 0.004, TEAL, 0.45 + 0.05 * math.sin(i * 2.6), 0.77, 0.05 * math.cos(i * 3.7), 5) for i in range(12)]
    # A post through the middle holds up a striped umbrella.
    parts += [cyl(0.075, 1.9, 0, 0.75, 0, CREAM), *[lathe([[0.0385, 0], [0.0385, 0.07]], 0, 0.95 + i * 0.3, 0, CORAL, 14) for i in range(6)], sph(0.12, 0.12, 0.12, 0, 2.7, 0, GOLD, 12)]
    n, r = 16, 1.02
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        mid, half = math.degrees((a0 + a1) / 2), r * math.sin(math.pi / n)
        far = r * math.cos(math.pi / n)
        tall = math.hypot(far, 0.42)
        if i == 11: # One panel has gone.
            parts.append(prism([[-half, 0], [-half + 0.09, 0], [0.01, tall], [0, tall]], 0.008, 0, 0, 0, "#a8503f r0.95"))
        else:
            parts.append(prism([[-half, 0], [half, 0], [0, tall]], 0.008, 0, 0, 0, "#a8503f r0.95" if i % 2 else "#cbbd9f r0.95"))
        up = math.degrees(math.atan2(far, 0.42))
        m = math.radians(mid)
        at_middle(parts[-1], 0.5 * far * math.sin(m), 2.44, 0.5 * far * math.cos(m), -up, rn(mid), 0)
        if i != 11:
            edge = prism([[-half, 0.15], [half, 0.15], *[[q, t] for q, t in arc(0, 0.11, half, 0, -180, 6)]] if half < 0.11 else [[-half, 0.15], [half, 0.15], [half, 0.07], [half * 0.6, 0.02], [0, 0], [-half * 0.6, 0.02], [-half, 0.07]],
                         0.008, 0, 0, 0, "#cbbd9f r0.95" if i % 2 else "#a8503f r0.95")
            at_middle(edge, far * math.sin(m), 2.16, far * math.cos(m), 0, rn(mid), 0)
            parts.append(edge)
        parts.append(tube([[0, 2.66, 0], [r * math.sin(a0), 2.225, r * math.cos(a0)]], 0.007, IRON, 0, 0, 0, 5))
    parts += [hit(2.32, 0.75, 0.7, 0, 0, 0), hit(1.3, 0.75, 1.34, 0, 0, 0), hit(1.9, 0.75, 1.0, 0, 0, 0)]
    return prop(parts, script="pier/rolling_ducks")


def claw():
    w = 0.96
    parts = feet(w, 0.96) + [
        s(w, 0.7, 0.82, 0, 0.08, -0.07, WALL["teal"]), b(w + 0.04, 0.06, 0.98, 0, 0.08, 0, NAVY, r=0.01),
        *[b(0.115 if x < 0 else 0.58, 0.7, 0.14, x, 0.08, 0.41, WALL["teal"]) for x in (-0.4425, 0.19)], b(0.24, 0.34, 0.14, -0.27, 0.08, 0.41, WALL["teal"]),
        b(0.24, 0.13, 0.14, -0.27, 0.65, 0.41, WALL["teal"]), *frame(0.24, 0.22, -0.27, 0.425, 0.482, GOLD, 0.02, 0.014), b(0.24, 0.015, 0.2, -0.27, 0.42, 0.42, "#6d3a36 r0.95"),
        b(w, 0.11, 0.84, 0, 0.78, -0.06, WALL["teal"]),
        # A shelf at the front with the joystick and the button.
        b(w + 0.02, 0.05, 0.2, 0, 0.79, 0.48, "pier_iron_iron", r=0.015), cyl(0.07, 0.012, -0.16, 0.84, 0.54, BLACK), cyl(0.055, 0.014, 0.16, 0.84, 0.54, GOLD), cyl(0.042, 0.02, 0.16, 0.845, 0.54, "#a03b2c r0.35 g0.12"),
        # The bed the toys lie on, with the chute at the front left.
        b(0.54, 0.05, 0.8, 0.13, 0.88, 0, "#5d7a72 r1"), b(0.26, 0.05, 0.54, -0.27, 0.88, -0.13, "#5d7a72 r1"), b(0.25, 0.004, 0.27, -0.272, 0.892, 0.275, BLACK),
        b(0.9, 0.06, 0.03, 0, 0.87, 0.445, WALL["teal"]), *[b(0.03, 0.06, 0.88, x, 0.87, 0, WALL["teal"]) for x in (-0.435, 0.435)],
        b(0.008, 0.17, 0.26, -0.14, 0.9, 0.27, GLASS), b(0.26, 0.17, 0.008, -0.27, 0.9, 0.14, GLASS),
        b(0.012, 0.012, 0.26, -0.14, 1.07, 0.27, BRASS), b(0.26, 0.012, 0.012, -0.27, 1.07, 0.14, BRASS),
        # Corner posts, glass, rails for the bridge, and the head.
        *[b(0.045, 0.98, 0.045, x, 0.83, z, "pier_iron_coral", r=0.008) for x in (-0.455, 0.455) for z in (-0.455, 0.455)],
        b(0.88, 0.8, 0.02, 0, 0.9, -0.445, WALL["teal"]), b(0.87, 0.92, 0.006, 0, 0.88, 0.45, GLASS), *[b(0.006, 0.92, 0.87, x, 0.88, 0, GLASS) for x in (-0.45, 0.45)],
        *[b(0.022, 0.03, 0.86, x, 1.75, 0, STEEL) for x in (-0.41, 0.41)],
        b(w + 0.02, 0.03, w + 0.02, 0, 1.79, 0, DARK), b(w + 0.02, 0.27, 0.92, 0, 1.8, -0.02, WALL["teal"]), *frame(0.86, 0.24, 0, 1.812, 0.445, GOLD, 0.02, 0.016),
        b(w + 0.08, 0.05, w + 0.06, 0, 2.07, 0, CREAM, r=0.012), *[b(0.82, 0.014, 0.014, 0, 1.775, z, "#ffcf8e g1.6") for z in (-0.42, 0.42)],
        b(0.004, 0.2, 0.02, 0.4535, 1.3, 0.2, "#b9ab86 r0.95", turn=[24, 0, 0]),
    ]
    parts += horn(0.3, 2.16, 0.1)
    parts += [hit(w, 2.1, 0.94, 0, 0, 0), hit(w, 0.08, 0.16, 0, 0.77, 0.5)]
    return prop(parts, script="pier/rolling_claw")


def bench():
    parts = [b(1.5, 0.028, 0.095, 0, 0.42, -0.16 + i * 0.112, WALL["butter"] if i != 2 else "#8f8068 r0.95", r=0.008) for i in range(4)]
    parts += [b(1.5, 0.095, 0.026, 0, 0.56 + i * 0.125, -0.235 - 0.022 * i, WALL["butter"], r=0.008, turn=[-9, 0, 0]) for i in range(3)]
    for x in (-0.62, 0.62):
        parts += [tube([[0, 0.02, 0.24], [0, 0.2, 0.17], [0, 0.4, 0.2]], 0.018, RUSTY["iron"], x), tube([[0, 0.02, -0.3], [0, 0.22, -0.2], [0, 0.42, -0.2], [0, 0.9, -0.29]], 0.018, RUSTY["iron"], x),
                  tube([[0, 0.4, 0.2], [0, 0.62, 0.19], [0, 0.64, 0.1], [0, 0.62, -0.23]], 0.014, RUSTY["iron"], x), b(0.03, 0.03, 0.42, x, 0.39, 0, IRON)]
    parts += [hit(1.5, 0.45, 0.46, 0, 0, 0), hit(1.5, 0.5, 0.08, 0, 0.45, -0.27)]
    return prop(parts, seats=[{"at": [x, 0.45, 0.02], "size": [0.6, 0.95, 0.55]} for x in (-0.4, 0.4)])


# --- Level 37

def alley():
    """One roll-a-ball alley. The numbers are PierRollingAlleySim's."""
    half, top, tilt = 0.31, 0.78, 40.0
    c, sn = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))

    def board(u, v, high=0.0):
        return u, 0.8 + v * sn + high * c, -2.72 - v * c + high * sn
    w = 0.8
    parts = [
        s(w, 0.6, 3.5, 0, 0.1, -1.85, WALL["navy"]), b(w - 0.06, 0.1, 3.4, 0, 0, -1.85, DARK), b(w, 0.06, 0.03, 0, 0.12, -0.1, CORAL),
        b(w, 0.16, 0.06, 0, 0.62, -0.07, WALL["butter"]), b(w + 0.02, 0.03, 0.09, 0, 0.77, -0.065, WOOD, r=0.012),
        b(0.62, 0.03, 2.16, 0, top - 0.03, -1.12, "#a57c4c r0.45"),
        *[b(0.004, 0.0012, 2.1, x, top, -1.12, "#6d4e30 r0.6") for x in (-0.2, -0.1, 0, 0.1, 0.2)],
        *[prism([[-0.012, 0], [0.012, 0], [0, 0.05]], 0.0015, x, top - 0.024, -0.9 - 0.1 * abs(k), "#5a3a22 r0.6", turn=[-90, 0, 0]) for k, x in ((-2, -0.2), (-1, -0.1), (0, 0), (1, 0.1), (2, 0.2))],
        # Rails, and at the right the trough where the balls wait.
        b(0.04, 0.12, 2.6, -half - 0.02, 0.74, -1.35, CORAL, r=0.012), b(0.024, 0.09, 2.6, half + 0.012, 0.74, -1.35, CORAL, r=0.008), b(0.024, 0.09, 2.6, 0.394, 0.74, -1.35, CORAL, r=0.008),
        b(0.07, 0.02, 2.56, 0.352, 0.758, -1.35, "#4a3a2c r0.9"),
    ]
    hump = [[0.18 - 0.36, 0]] + [[-0.18 + 0.36 * i / 8, 0.05 + 1.3 * (0.36 * i / 8) ** 2] for i in range(9)] + [[0.18, 0]]
    parts.append(prism(hump, 0.62, 0, top - 0.05, -2.38, "#a57c4c r0.45", turn=[0, 90, 0]))
    parts.append(b(0.62, 0.02, 0.012, 0, top + 0.155, -2.562, BRASS))
    # The sloping board: cork, rings and holes.
    parts.append(at_middle(b(0.62, 0.03, 0.97, 0, 0, 0, "#b08c5c r0.95"), *board(0, 0.475, -0.015), tilt, 0, 0))
    paint = {0: TEAL, 1: CORAL, 2: NAVY}
    rings = [(0, 0.36, 0.21), (0, 0.4, 0.125), (0, 0.42, 0.055), (0, 0.69, 0.055), (-0.245, 0.83, 0.055), (0.245, 0.83, 0.055)]
    for i, (u, v, r) in enumerate(rings):
        parts.append(at_middle(lathe([[r + 0.004, 0], [r + 0.004, 0.054], [r, 0.057], [r - 0.004, 0.054], [r - 0.004, 0]], 0, 0, 0, paint.get(i, "#cfc0a0 r0.7"), 30 if r > 0.1 else 20), *board(u, v, 0.0285), tilt, 0, 0))
        if r > 0.06:
            parts.append(at_middle(cyl(2 * r, 0.002, 0, 0, 0, (CREAM, "#a57c4c r0.45")[i]), *board(u, v, 0.001 + 0.0012 * i), tilt, 0, 0))
    for u, v, r in ((0, 0.204, 0.046), (0, 0.32, 0.042), (0, 0.42, 0.05), (0, 0.69, 0.05), (-0.245, 0.83, 0.05), (0.245, 0.83, 0.05)):
        parts.append(at_middle(cyl(2 * r, 0.002, 0, 0, 0, BLACK), *board(u, v, 0.0045), tilt, 0, 0))
    parts.append(at_middle(b(0.62, 0.003, 0.075, 0, 0, 0, BLACK), *board(0, 0.02, 0.001), tilt, 0, 0))
    # The sides, the net over the top and the box at the back with the score.
    wing = [[-0.56, 0], [0.56, 0], [0.56, 1.02], [0.42, 1.02], [-0.32, 0.3], [-0.56, 0.24]]
    for x in (-half - 0.025, half + 0.025):
        parts.append(prism(wing, 0.03, x * 1.007, 0.66, -3.05, WALL["coral"], turn=[0, 90, 0]))
        for z0, z1 in ((-2.5, -3.47), (-2.74, -3.47), (-2.98, -3.47)):
            parts.append(tube([[0, 0.98 + (-2.5 - z0) * 0.7, z0], [0, 2.12, z0 - 0.02]], 0.0035, IRON, x, 0, 0, 5))
        for y in (1.32, 1.58, 1.85, 2.12):
            parts.append(tube([[0, y, -2.5], [0, y, -3.46]], 0.0035, IRON, x, 0, 0, 5))
    parts += [tube([[-half - 0.025, 2.12, z], [half + 0.025, 2.12, z]], 0.0035, IRON, 0, 0, 0, 5) for z in (-2.5, -2.74, -2.98, -3.22, -3.44)]
    parts += [tube([[x, 2.12, -2.5], [x, 2.12, -3.46]], 0.0035, IRON, 0, 0, 0, 5) for x in (-0.16, 0, 0.16)]
    parts += [s(w, 1.48, 0.16, 0, 0.7, -3.56, WALL["navy"]), b(w + 0.05, 0.05, 0.24, 0, 2.18, -3.56, CREAM, r=0.012), *frame(0.62, 0.39, 0, 1.685, -3.465, GOLD, 0.02, 0.016),
              b(0.34, 0.16, 0.014, 0, 1.495, -3.482, GOLD, r=0.006), b(0.28, 0.13, 0.018, 0, 1.51, -3.481, BLACK), b(0.62, 0.012, 0.014, 0, 1.447, -3.445, BRASS),
              *bulbs(-0.34, 0.34, 2.15, -3.47, 0.085)]
    parts += [hit(w, 1.0, 3.5, 0, 0, -1.85), hit(w, 1.2, 1.1, 0, 1.0, -3.1)]
    return prop(parts, script="pier/rolling_alley")


def race():
    parts = booth(3.8, 2.3, "teal", wall=WALL["cream"])
    for i in range(4):
        x = (i - 1.5) * 0.9
        parts += [cyl(0.09, 0.012, x, 0.95, -0.2, IRON), cyl(0.028, 0.12, x, 0.955, -0.2, BRASS), b(0.05, 0.02, 0.05, x, 1.045, -0.2, BRASS, r=0.006),
                  tube([[0, 1.0, -0.16], [0.03, 0.965, -0.24], [0.02, 0.962, -0.36], [0.05, 0.9, -0.47], [0.02, 0.5, -0.5]], 0.009, "#3a2a24 r0.8", x, 0, 0, 7),
                  # The clown's stand, with a drain under his chin.
                  cyl(0.07, 0.2, x, 0.93, -1.85, CORAL if i % 2 else TEAL), b(0.24, 0.05, 0.16, x, 0.905, -1.75, RUSTY["iron"], r=0.012),
                  ]
        parts += [b(0.6, 0.18, 0.012, x, 0.68, 0.012, (CORAL, TEAL, BUTTER, "#8d97a5 r0.75")[i])]
    parts += [b(3.6, 0.9, 0.42, 0, 0, -1.92, WALL["teal"]), b(3.66, 0.03, 0.46, 0, 0.9, -1.9, WOOD, r=0.01), *frame(3.6, 1.3, 0, 1.41, -2.095, GOLD, 0.04, 0.03)]
    parts += [b(3.5, 0.02, 1.0, 0, 0.02, -0.95, "pier_boards_dark"), b(0.9, 0.004, 0.5, 0.4, 0.042, -1.0, "#2a3230 r0.12")] # Sixty years of drips.
    parts += horn(1.6, 2.66, -1.95)
    return prop(parts, script="pier/rolling_race")


def redemption():
    parts = booth(5.0, 1.8, "red", wall=WALL["butter"])
    # The glass case on the counter.
    x0, x1, y0 = -2.32, -0.14, 0.95
    mid, long = (x0 + x1) / 2, x1 - x0
    parts += [b(long, 0.012, 0.3, mid, y0, -0.2, "#7a3a36 r1"), b(long, 0.006, 0.3, mid, y0 + 0.27, -0.2, GLASS), b(long, 0.27, 0.005, mid, y0, -0.052, GLASS)]
    parts += [tube([[x0, y0 + h, z], [x1, y0 + h, z]], 0.007, BRASS, 0, 0, 0, 6) for h, z in ((0.012, -0.05), (0.27, -0.05), (0.27, -0.35), (0.012, -0.35))]
    parts += [tube([[x, y0, z], [x, y0 + 0.27, z]], 0.007, BRASS, 0, 0, 0, 6) for x in (x0, x1) for z in (-0.05, -0.35)]
    # Shelves at the back.
    for y in (1.2, 1.74):
        parts += [b(2.62, 0.035, 0.34, -1.28, y - 0.035, -1.46, WOOD, r=0.008), b(2.62, 0.05, 0.012, -1.28, y - 0.075, -1.29, CORAL)]
        parts += [prism([[-0.12, 0.16], [0.12, 0.16], [0.12, 0.13], [-0.09, 0]], 0.03, x, y - 0.195, -1.56, GOLD, turn=[0, 90, 0]) for x in (-2.4, -1.28, -0.16)]
    parts += [s(2.62, 0.75, 0.4, -1.28, 0, -1.5, WALL["coral"]), b(2.66, 0.035, 0.46, -1.28, 0.75, -1.48, WOOD, r=0.01)]
    parts += [b(0.4, 0.28, 0.012, -2.3 + 0.5 * i, 0.38, -1.295, WALL["butter"]) for i in range(5)] + [sph(0.03, 0.03, 0.03, -2.3 + 0.5 * i, 0.5, -1.28, BRASS, 8) for i in range(5)]
    # The bear's own throne.
    parts += [s(0.95, 1.08, 0.72, 0.72, 0, -1.32, WALL["navy"]), b(1.02, 0.04, 0.8, 0.72, 1.08, -1.3, "#7a3a36 r1", r=0.01), b(0.98, 0.05, 0.02, 0.72, 1.05, -0.9, GOLD),
              prism([[-0.5, 0], [0.5, 0], [0.5, 0.7], *[[q, t] for q, t in arc(0, 0.7, 0.5, 0, 180, 12)][1:-1], [-0.5, 0.7]], 0.05, 0.72, 1.12, -1.7, WALL["coral"])]
    parts += [sph(0.045, 0.045, 0.045, 0.72 + 0.46 * math.cos(math.radians(a)), 1.8 + 0.46 * math.sin(math.radians(a)), -1.66, DEAD_BULB if a in (40, 120) else BULB, 6) for a in range(0, 181, 20)]
    # A corner for the boxes nobody unpacked.
    parts += [b(0.5, 0.34, 0.4, 1.9, 0, -1.45, "#9a7f5c r0.95", turn=[0, 6, 0]), b(0.42, 0.3, 0.36, 1.86, 0.34, -1.48, "#8f7550 r0.95", turn=[0, -9, 0]), b(0.3, 0.2, 0.3, 1.94, 0.64, -1.46, "#a08762 r0.95", turn=[0, 14, 0])]
    parts += [b(0.05, 0.342, 0.405, 1.9, 0, -1.45, "#b9ab86 r0.95", turn=[0, 6, 0]), b(0.045, 0.302, 0.365, 1.86, 0.34, -1.48, "#b9ab86 r0.95", turn=[0, -9, 0])]
    parts += [b(0.5, 0.02, 0.36, 1.75, 0.95, -0.2, "#6d3a36 r0.95")]
    # Pennants along the wall, some of them lost.
    for i in range(24):
        if i not in (5, 6, 15):
            x, low = -2.35 + i * 0.204, 0.05 * math.sin(math.pi * (i % 8) / 7)
            parts.append(prism([[-0.075, 0.17], [0.075, 0.17], [0, 0]], 0.004, x, 2.3 - low, -1.73, (CORAL, CREAM, TEAL, BUTTER)[i % 4], turn=[0, 0, 3 * math.sin(i * 2.1)]))
    for j in range(3):
        parts.append(tube([[-2.4 + 1.632 * j + 1.632 * k / 8, 2.47 - 0.05 * math.sin(math.pi * k / 8), 0] for k in range(9)], 0.004, "#3a342c r0.9", 0, 0, -1.725, 5))
    return prop(parts, script="pier/rolling_counter")


# Every paint in a prop is drawn on its own, so near ones become one of these.
PALETTE = [CREAM, CORAL, TEAL, BUTTER, NAVY, WOOD, "#a57c4c r0.45", GOLD, STEEL, IRON, BLACK, BULB, GLASS]


def _look(paint):
    code, *words = paint.split()
    finish = {w[0]: float(w[1:]) for w in words}
    return [*(int(code[i:i + 2], 16) / 255 for i in (1, 3, 5)), finish.get("m", 0) * 0.5, min(finish.get("g", 0), 1) * 2, (1 - finish.get("a", 1)) * 3]


def few_paints(made):
    for part in made["boxes"]:
        if part["material"].startswith("#"):
            part["material"] = min(PALETTE, key=lambda other: math.dist(_look(part["material"]), _look(other)))
        elif part["material"] in (RUSTY["iron"], RUSTY["coral"]) and max(part["size"]) < 1.2:
            part["material"] = IRON if part["material"] == RUSTY["iron"] else CORAL
    return made


PROPS = {
    "pier_rolling_gulls": few_paints(gulls()),
    "pier_rolling_pennies": few_paints(penny_pusher()),
    "pier_rolling_ducks": few_paints(pond()),
    "pier_rolling_claw": few_paints(claw()),
    "pier_rolling_bench": few_paints(bench()),
    "pier_rolling_alley": few_paints(alley()),
    "pier_rolling_race": few_paints(race()),
    "pier_rolling_counter": few_paints(redemption()),
}


def place():
    props = on(1,
               P("rolling_gulls", "pier_rolling_gulls", -9.65, 3.0, 90),
               P("rolling_pennies", "pier_rolling_pennies", -9.72, 5.1, 90),
               P("rolling_ducks", "pier_rolling_ducks", -9.4, 7.9, 90),
               P("rolling_claw", "pier_rolling_claw", -9.68, 10.4, 90),
               P("rolling_bench", "pier_rolling_bench", -9.85, 12.6, 90))
    props += [sign("rolling_duck_sign", -8.56, 7.9, 90, 1.82, "DUCK POND", 1.15, 0.36, 1, bulbs=False, both_sides=True)]
    props += on(2,
                *[P(f"rolling_alley_{i + 1}", "pier_rolling_alley", 11.0, 4.95 + 0.83 * i, -90, number=i + 1) for i in range(3)],
                P("rolling_race", "pier_rolling_race", 12.35, 9.45, -90),
                P("rolling_counter", "pier_rolling_counter", 9.85, 12.75, 180),
                P("rolling_rules", "document", 13.1, 11.39, 0, 1.36, text="pier_rolling/rules", standing=True),
                P("rolling_window_bench", "pier_rolling_bench", 13.75, 13.0, 0))
    props += [sign("rolling_race_sign", 12.22, 9.45, -90, 3.02, "SQUIRT REGATTA", 2.4, 0.42, 2, board="pier_wall_teal", chase=3.0),
              sign("rolling_counter_sign", 9.85, 12.62, 180, 3.02, "REDEMPTION", 2.6, 0.42, 2, small="TICKETS TAKEN HERE", chase=2.0)]
    lights = on(1,
                Lt("rolling_gulls_light", -8.9, 3.0, 2.7, (0.2, 0.2), 0.9, 3.6, WARM, panel=False),
                Lt("rolling_pennies_light", -9.0, 5.2, 2.5, (0.2, 0.2), 0.7, 3.0, WARM, panel=False),
                Lt("rolling_ducks_light", -9.4, 7.9, 2.1, (0.2, 0.2), 0.8, 3.0, WARM, panel=False),
                Lt("rolling_claw_light", -8.9, 10.5, 2.5, (0.2, 0.2), 0.8, 3.4, ROSE, panel=False),
                Lt("rolling_toys_light", -9.68, 10.4, 1.7, (0.1, 0.1), 0.35, 1.3, WARM, panel=False))
    lights += on(2,
                 Lt("rolling_alley_light", 12.2, 5.8, 3.0, (0.2, 0.2), 1.0, 4.5, WARM, panel=False),
                 Lt("rolling_race_light", 13.3, 9.45, 2.75, (0.2, 0.2), 1.0, 3.6, WARM, panel=False),
                 Lt("rolling_counter_light", 8.7, 13.4, 2.7, (0.2, 0.2), 0.8, 3.4, WARM, panel=False, rep=(2, 1, 2.3, 0)))
    return {"props": props, "lights": lights}


def _near(name, node, level, fov, seat="Station"):
    return {"name": name, "level": level, "at": [7, 1.67, 3.4], "yaw": 0, "pitch": 0, "fov": fov, "station": f"Generated/Props/{node}/{seat}", "use": True}


VIEWS = [
    {"name": "row", "level": 36, "at": [-6.6, 1.67, 13.2], "yaw": 38, "pitch": -6},
    {"name": "row_north", "level": 36, "at": [-6.9, 1.67, 1.9], "yaw": 142, "pitch": -6},
    {"name": "pond", "level": 36, "at": [-7.6, 1.67, 6.4], "yaw": 128, "pitch": -14},
    {"name": "cabinets", "level": 36, "at": [-7.4, 1.6, 4.2], "yaw": 92, "pitch": -8},
    {"name": "claw_side", "level": 36, "at": [-8.3, 1.55, 11.5], "yaw": 52, "pitch": -8},
    _near("gulls_play", "RollingGulls", level=36, fov=62), _near("pennies_play", "RollingPennies", level=36, fov=56),
    _near("ducks_play", "RollingDucks", level=36, fov=62), _near("claw_play", "RollingClaw", level=36, fov=52),
    {"name": "deck", "level": 37, "at": [6.6, 1.67, 8.2], "yaw": -100, "pitch": -2},
    {"name": "alleys", "level": 37, "at": [9.6, 1.67, 7.3], "yaw": -62, "pitch": -10},
    {"name": "race", "level": 37, "at": [10.2, 1.67, 9.0], "yaw": -96, "pitch": 2},
    {"name": "counter", "level": 37, "at": [9.6, 1.67, 10.3], "yaw": 180, "pitch": -2},
    {"name": "board", "level": 37, "at": [13.0, 1.75, 4.95], "yaw": -90, "pitch": -22},
    _near("alley_play", "RollingAlley2", level=37, fov=52), _near("race_play", "RollingRace", level=37, fov=62, seat="Station2"), _near("counter_play", "RollingCounter", level=37, fov=50),
]
