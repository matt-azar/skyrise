"""The suite's furniture, walls and dinner. The bed and the slab are in white_room_shell.py.

The kinds without "suite" in their names are for the whole floor to share.
"""
from floor_kit import *
from white_room_shell import WHITE, QUILT, LINEN

GOLD = "#c4a866 r0.38 m0.35" # Full metal looks black where there is nothing bright to mirror.

STONE = "#eceee9 r0.25"
SHADE = "#b9c2b4 r0.75"
S = "res://game/props/white_room/suite_"


def leg(tall, x, z, thick=1.0, y=0):
    """A tapering turned leg with a gilt foot and collar."""
    t = thick
    return [lathe([[0.012 * t, 0], [0.017 * t, 0.012], [0.012 * t, 0.03], [0, 0.03]], x, y, z, GOLD, sides=18),
            lathe([[0.012 * t, 0.028], [0.024 * t, tall - 0.1], [0.018 * t, tall - 0.085], [0.029 * t, tall - 0.07], [0.029 * t, tall]], x, y, z, WHITE, sides=18),
            lathe([[0.02 * t, 0], [0.026 * t, 0.006], [0.02 * t, 0.012]], x, y + tall - 0.094, z, GOLD, sides=18)]


def bow(w, y, z, x=0):
    """A gilt ribbon knot, for the top of a frame."""
    return [sph(0.036, 0.036, 0.022, x, y - 0.018, z, GOLD, sides=10),
            *[sph(w, 0.05, 0.016, x + side * (w * 0.5 + 0.012), y - 0.02, z, GOLD, sides=10) for side in (-1, 1)]]


def oval(w, h, depth, x, y, z, mat, turn=None, n=28):
    pts = [[w / 2 * math.sin(2 * math.pi * i / n), h / 2 - h / 2 * math.cos(2 * math.pi * i / n)] for i in range(n)]
    return prism(pts, depth, x, y, z, mat, turn=turn)


def back(w, h, y, z, lean):
    """An upholstered oval back in a molded frame, leaning away from the sitter."""
    a = math.radians(lean)
    out = lambda d: (y + 0.0, z + d)
    loop = [[w / 2 * math.sin(2 * math.pi * i / 28), h / 2 - h / 2 * math.cos(2 * math.pi * i / 28), 0] for i in range(29)]
    tilt = lambda p: [p[0], p[1] * math.cos(a) , -p[1] * math.sin(a)]
    return [tube([tilt(p) for p in loop], 0.019, WHITE, 0, y, z, sides=8),
            tube([tilt([p[0] * 0.93, h / 2 + (p[1] - h / 2) * 0.93, 0.017]) for p in loop], 0.0045, GOLD, 0, y, z + 0.018, sides=6),
            *[b(w * 0.9, h * 0.9, d, 0, y + h * 0.05 - (h * 0.9) * (1 - math.cos(a)) / 2, z - math.sin(a) * h / 2 + o, QUILT, turn=[-lean, 0, 0], shape="sphere", sides=20) for d, o in ((0.09, 0.012), (0.05, -0.012))],
            *[{**q, "at": [q["at"][0], rn(y + h * math.cos(a) - 0.012), rn(z - h * math.sin(a))]} for q in bow(0.06, 0, 0)]]


def seat(w, d, y, z=0):
    return [b(w, 0.055, d, 0, y - 0.095, z, WHITE, r=0.012), b(w - 0.03, 0.006, d + 0.004, 0, y - 0.075, z, GOLD),
            b(w - 0.03, 0.08, d - 0.03, 0, y - 0.05, z, QUILT, r=0.036), hit(w, y, d, 0, 0, z)]


def arm(x, y, z0, z1):
    side = 1 if x > 0 else -1
    return [tube([[0, 0.02, z0], [side * 0.01, 0.04, z0 * 0.4 + z1 * 0.6 - 0.1], [side * 0.012, 0.03, z1 - 0.03], [side * 0.01, 0, z1], [side * 0.004, -0.03, z1 - 0.012]], 0.017, WHITE, x, y, 0, sides=8),
            tube([[0, 0, z1 - 0.05], [0, 0.12, z1 - 0.075], [0, 0.24, z1 - 0.02]], 0.017, WHITE, x, y - 0.23, 0, sides=8),
            b(0.05, 0.034, 0.2, x + side * 0.006, y + 0.032, (z0 + z1) / 2, QUILT, r=0.016)]


def chest(w, d, h, legs):
    """The case of a small commode, open where the drawers go."""
    return [*[p for x in (-1, 1) for z in (-1, 1) for p in leg(legs, x * (w / 2 - 0.025), z * (d / 2 - 0.025))],
            *[b(0.025, h - legs - 0.02, d, x * (w / 2 - 0.0125), legs, 0, WHITE) for x in (-1, 1)],
            b(w - 0.05, h - legs - 0.02, 0.015, 0, legs, -d / 2 + 0.01, WHITE), b(w - 0.04, 0.02, d - 0.01, 0, legs, 0, WHITE),
            b(w + 0.03, 0.022, d + 0.03, 0, h - 0.022, 0, STONE, r=0.009), b(w + 0.008, 0.008, d + 0.008, 0, h - 0.03, 0, GOLD),
            hit(w, h, d, 0, 0, 0)]


def round_table():
    top, high = 1.24, 0.74
    parts = [lathe([[0, 0], [top / 2 - 0.053, 0], [top / 2 - 0.05, 0.003], [top / 2 - 0.05, 0.06]], 0, high - 0.092, 0, WHITE, sides=56), lathe([[top / 2 - 0.05, 0], [top / 2 - 0.044, 0.003], [top / 2 - 0.05, 0.006]], 0, high - 0.075, 0, GOLD, sides=56),
             lathe([[0, 0], [top / 2 - 0.03, 0], [top / 2 - 0.004, 0.012], [top / 2, 0.022], [top / 2 - 0.006, 0.032], [0, 0.032]], 0, high - 0.032, 0, WHITE, sides=56)]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        parts += leg(high - 0.05, math.cos(a) * 0.5, math.sin(a) * 0.5, 1.35)
    for i in range(24): # Beads round the apron.
        a = i * math.pi / 12
        parts.append(sph(0.016, 0.016, 0.016, math.cos(a) * 0.572, high - 0.07, math.sin(a) * 0.572, GOLD, sides=10))
    return parts + [hit(1.1, high, 0.6, 0, 0, 0), hit(0.6, high, 1.1, 0, 0, 0)]


def console():
    w, d, h = 1.24, 0.4, 0.88
    front = [[-w / 2, 0], [-w / 2, 0.1]] + [[-w / 2 + 0.02 + (w - 0.04) * i / 20, 0.1 + (d - 0.1) * math.sin(math.pi * (i + 0.6) / 21.2) ** 0.6] for i in range(21)] + [[w / 2, 0.1], [w / 2, 0]]
    lie = lambda s, thick, y, mat: prism([[p[0] * s, p[1] * s] for p in front], thick, 0, y - d * s / 2 , -d / 2 + d * s / 2, mat, turn=[90, 0, 0])
    parts = [lie(1.0, 0.03, h - 0.015, STONE), lie(0.965, 0.09, h - 0.075, WHITE), lie(0.972, 0.006, h - 0.115, GOLD), lie(0.972, 0.005, h - 0.04, GOLD), lie(0.62, 0.025, 0.16, WHITE)]
    for x, z in ((-0.55, -0.14), (0.55, -0.14), (-0.36, 0.09), (0.36, 0.09)):
        parts += leg(h - 0.1, x, z, 1.15)
    for side in (-1, 1): # A gilt garland between the front legs.
        parts.append(tube([[side * 0.33 * (1 - i / 8), 0.07 - 0.07 * math.sin(math.pi * i / 8 * 0.5 + 0) + 0.05 * (i / 8) ** 2, 0] for i in range(9)], 0.009, GOLD, 0, h - 0.24, 0.175, sides=6))
    parts += [lathe([[0, 0], [0.05, 0], [0.036, 0.02], [0.06, 0.07], [0.052, 0.13], [0.03, 0.15], [0.036, 0.165], [0, 0.18]], 0, 0.1725, -0.08, GOLD, sides=16), *bow(0.07, h - 0.1, 0.19)]
    return parts + [hit(w, h, d, 0, 0, 0)]


def niche():
    """An arched recess that stands out from a flat wall. The back of it is z = 0."""
    w, arch, deep, plinth, top = 0.74, 1.72, 0.3, 0.62, 2.72
    r = w / 2
    curve = [[-r * math.cos(math.pi * i / 16), arch + r * math.sin(math.pi * i / 16)] for i in range(17)]
    full = w / 2 + 0.13
    face = [[-full, 0], [-full, top - plinth]] + [[full, top - plinth], [full, 0], [r, 0]] + curve[::-1] + [[-r, 0]]
    ring = [[p[0] * 1.06, p[1] if p[1] < arch + 0.001 else arch + (p[1] - arch) * 1.06, 0] for p in curve]
    parts = [prism(face, 0.04, 0, plinth, deep - 0.02, WHITE),
             b(2 * full + 0.06, plinth - 0.03, deep + 0.06, 0, 0, deep / 2 + 0.03, WHITE), b(2 * full + 0.1, 0.03, deep + 0.09, 0, plinth - 0.03, deep / 2 + 0.03, STONE, r=0.012),
             b(2 * full + 0.1, 0.1, deep + 0.09, 0, 0, deep / 2 + 0.03, WHITE), b(2 * full + 0.065, 0.008, deep + 0.066, 0, 0.1, deep / 2 + 0.03, GOLD),
             b(2 * full + 0.06, 0.05, deep + 0.05, 0, top, deep / 2, WHITE, r=0.012), b(2 * full + 0.12, 0.03, deep + 0.08, 0, top + 0.05, deep / 2, WHITE, r=0.01), b(2 * full + 0.03, 0.008, deep + 0.03, 0, top - 0.008, deep / 2, GOLD),
             *[b(0.02, top - plinth, deep - 0.03, side * (full - 0.01), plinth, deep / 2 - 0.02, WHITE) for side in (-1, 1)],
             tube([[-r * 1.06, 0, 0]] + ring + [[r * 1.06, 0, 0]], 0.009, GOLD, 0, plinth, deep + 0.002, sides=6),
             b(2 * full - 0.02, 0.02, deep - 0.03, 0, top - 0.02, deep / 2 - 0.02, SHADE)]
    for i in range(9): # The hollow behind the arch.
        a = math.pi * (i + 0.5) / 9
        parts.append(b(2 * r * math.sin(math.pi / 18) + 0.024, top - plinth, 0.012, -r * math.cos(a) * 1.06, plinth, deep - 0.05 - (deep - 0.07) * math.sin(a), SHADE,
                       turn=[0, math.degrees(math.atan2(math.cos(a) * (deep - 0.07), math.sin(a) * r)), 0]))
    parts += [lathe([[0, 0], [0.03, 0.004], [0.05, 0.03], [0.036, 0.07], [0.014, 0.1], [0, 0.11]], 0, plinth + arch + r + 0.02, deep + 0.004, GOLD, sides=14),
              *[b(0.34, 0.012, 0.006, x, 0.18 + 0.32 * k, deep + 0.062, GOLD) for x in (-0.24, 0.24) for k in (0, 1)],
              *[b(0.012, 0.332, 0.006, x + e * 0.164, 0.18, deep + 0.062, GOLD) for x in (-0.24, 0.24) for e in (-1, 1)]]
    return parts + [hit(2 * full + 0.06, 0.62, deep + 0.06, 0, 0, deep / 2 + 0.03), *[hit(0.13, top - plinth, deep, side * (r + 0.065), plinth, deep / 2) for side in (-1, 1)]]


KINDS = {
    "wr_dining_table": prop(round_table()),
    "wr_dining_chair": prop([*[p for x in (-0.2, 0.2) for z in (-0.19, 0.19) for p in leg(0.4, x, z)], *seat(0.48, 0.46, 0.48),
                             *[tube([[0, 0, 0], [0, 0.12, -0.02]], 0.013, WHITE, x, 0.4, -0.2) for x in (-0.13, 0.13)], *back(0.44, 0.48, 0.5, -0.215, 9)],
                            seats=[{"at": [0, 0.47, 0.02], "size": [0.5, 1.0, 0.5]}]),
    "wr_armchair": prop([*[p for x in (-0.28, 0.28) for z in (-0.25, 0.25) for p in leg(0.34, x, z, 1.15)], *seat(0.66, 0.62, 0.44),
                         *[tube([[0, 0, 0], [0, 0.14, -0.03]], 0.016, WHITE, x, 0.34, -0.27) for x in (-0.19, 0.19)], *back(0.6, 0.56, 0.46, -0.285, 14),
                         *[q for x in (-0.31, 0.31) for q in arm(x, 0.64, -0.3, 0.2)]],
                        seats=[{"at": [0, 0.43, 0.04], "size": [0.66, 1.0, 0.66]}]),
    "wr_sofa": prop([*[p for x in (-0.92, -0.31, 0.31, 0.92) for z in (-0.27, 0.27) for p in leg(0.34, x, z, 1.15)], *seat(1.98, 0.66, 0.44),
                     b(1.96, 0.05, 0.05, 0, 0.42, -0.3, WHITE, r=0.012), b(1.94, 0.05, 0.05, 0, 0.94, -0.36, WHITE, r=0.016), b(1.9, 0.006, 0.054, 0, 0.945, -0.36, GOLD),
                     *[b(0.05, 0.55, 0.05, x, 0.42, -0.335, WHITE, r=0.012, turn=[-6, 0, 0]) for x in (-0.96, -0.32, 0.32, 0.96)],
                     *[b(0.6, 0.47, 0.09, x, 0.46, -0.31, QUILT, r=0.04, turn=[-6, 0, 0]) for x in (-0.64, 0, 0.64)],
                     prism([[-0.4 + 0.8 * i / 16, 0.09 * math.sin(math.pi * i / 16) ** 1.4] for i in range(17)] , 0.045, 0, 0.98, -0.36, WHITE), *bow(0.09, 1.09, -0.335),
                     *[q for x in (-0.98, 0.98) for q in arm(x, 0.66, -0.34, 0.24)]],
                    seats=[{"at": [x, 0.43, 0.04], "size": [0.62, 1.0, 0.7]} for x in (-0.64, 0, 0.64)]),
    "wr_nightstand": prop(chest(0.5, 0.4, 0.64, 0.24), script="white_room/suite_nightstand"),
    "wr_console": prop(console()),
    "wr_niche": prop(niche()),
    "wr_lamp": prop([lathe([[0, 0], [0.075, 0], [0.078, 0.012], [0.05, 0.022], [0.026, 0.05], [0.05, 0.12], [0.058, 0.17], [0.036, 0.23], [0.016, 0.25], [0.014, 0.3], [0, 0.3]], 0, 0, 0, STONE, sides=20),
                     lathe([[0.079, 0], [0.083, 0.006], [0.079, 0.012]], 0, 0.004, 0, GOLD, sides=20), lathe([[0.056, 0], [0.062, 0.006], [0.056, 0.012]], 0, 0.165, 0, GOLD, sides=20),
                     cyl(0.012, 0.16, 0, 0.29, 0, GOLD), sph(0.022, 0.026, 0.022, 0, 0.525, 0, GOLD, sides=10)], script="white_room/suite_lamp"),
}


# --- The walls

def molding(x0, x1, y0, y1, gilt=True):
    """A raised frame on a wall, with its corners stepped in."""
    parts = []
    for d, w, deep, mat in ((0, 0.034, 0.02, WHITE), (0.034, 0.016, 0.011, WHITE), *([(0.062, 0.006, 0.006, GOLD)] if gilt else [])):
        a, c, e, f = x0 + d, x1 - d, y0 + d, y1 - d
        parts += [b(c - a, w, deep, (a + c) / 2, y, deep / 2, mat) for y in (e, f - w)]
        parts += [b(w, f - e - 2 * w, deep, x, e + w, deep / 2, mat) for x in (a + w / 2, c - w / 2)]
    if gilt:
        parts += [lathe([[0, 0], [0.026, 0.004], [0.02, 0.012], [0.01, 0.01], [0, 0.018]], x, y - 0.009, 0.012, GOLD, sides=12, turn=[90, 0, 0]) for x in (x0 + 0.017, x1 - 0.017) for y in (y0 + 0.017, y1 - 0.017)]
    return parts


def run(x0, x1, y, h, deep, mat=WHITE):
    return b(x1 - x0, h, deep, (x0 + x1) / 2, y, deep / 2, mat)


def boiserie(start, end, panels, doors=(), window=None, low=()):
    """The paneling of one wall, in meters along it. `panels` are (from, to), and those in
    `low` have only an upper part. The origin is the middle of the wall, at its foot."""
    parts = []
    cuts = sorted([(at - w / 2 - 0.12, at + w / 2 + 0.12) for at, w, _ in doors])
    spans, x = [], start
    for a, c in cuts:
        spans.append((x, a)); x = c
    spans.append((x, end))
    for a, c in spans:
        parts += [run(a, c, 0, 0.15, 0.022), run(a, c, 0.15, 0.022, 0.032), run(a, c, 0.172, 0.006, 0.026, GOLD)]
        for d0, d1 in ([(a, window[0]), (window[1], c)] if window else [(a, c)]):
            parts += [run(d0, d1, 0.9, 0.05, 0.026), run(d0, d1, 0.915, 0.02, 0.04), run(d0, d1, 0.95, 0.005, 0.03, GOLD)]
    for a, c in panels:
        if (a, c) not in low:
            parts += molding(a, c, 0.25, 0.83, gilt=False)
        parts += molding(a, c, 1.06, 3.24)
    for at, w, h in doors:
        parts += [b(0.1, h + 0.1, 0.03, at + s * (w / 2 + 0.07), 0, 0.015, WHITE) for s in (-1, 1)] + [b(0.03, h + 0.1, 0.042, at + s * (w / 2 + 0.105), 0, 0.021, WHITE) for s in (-1, 1)]
        parts += [run(at - w / 2 - 0.12, at + w / 2 + 0.12, h + 0.02, 0.1, 0.03), run(at - w / 2 - 0.16, at + w / 2 + 0.16, h + 0.12, 0.03, 0.06), run(at - w / 2 - 0.13, at + w / 2 + 0.13, h + 0.112, 0.008, 0.036, GOLD)]
        parts += molding(at - w / 2 - 0.12, at + w / 2 + 0.12, h + 0.24, 3.24)
    if window:
        parts += molding(window[0], window[1], 0.24, 0.5, gilt=False) + molding(window[0], window[1], 2.98, 3.24)
    # The cornice, with a row of teeth under it.
    parts += [run(start, end, 3.4, 0.03, 0.03), run(start, end, 3.43, 0.006, 0.026, GOLD), run(start, end, 3.52, 0.07, 0.09), run(start, end, 3.59, 0.05, 0.13), run(start, end, 3.64, 0.11, 0.17)]
    count = int((end - start) / 0.11)
    parts += [b(0.055, 0.05, 0.06, start + (end - start) * (i + 0.5) / count, 3.47, 0.03, WHITE) for i in range(count)]
    return parts


def wall_kind(start, end, sign, **k):
    """`sign` is the way the wall's own x runs: 1 with the plan, -1 against it."""
    mid = (start + end) / 2
    flip = lambda a, c: tuple(sorted(((a - mid) * sign, (c - mid) * sign)))
    k["panels"] = [flip(*q) for q in k["panels"]]
    k["low"] = [flip(*q) for q in k.get("low", ())]
    k["doors"] = [((at - mid) * sign, w, h) for at, w, h in k.get("doors", ())]
    if "window" in k:
        k["window"] = flip(*k["window"])
    return prop(boiserie(start - mid, end - mid, **k), merge=True)


KINDS.update({
    "wr_suite_wall_north": wall_kind(1.8, 17.1, 1, panels=[(1.98, 3.86), (5.38, 7.3), (7.46, 10.34), (10.5, 12.5), (14.1, 16.92)], doors=[(4.6, 0.95, 2.1), (13.3, 0.95, 2.1)]),
    "wr_suite_wall_south": wall_kind(1.8, 17.1, -1, panels=[(1.98, 3.82), (3.98, 6.42), (6.58, 8.42), (10.54, 14.66), (16.4, 16.94)]),
    "wr_suite_wall_west": wall_kind(3.3, 14.85, -1, panels=[(3.48, 4.5), (4.66, 6.54), (6.7, 8.1), (9.9, 12.2), (12.36, 14.67)], doors=[(9.0, 1.1, 2.3)]),
    "wr_suite_wall_east": wall_kind(3.3, 14.85, 1, panels=[(3.48, 6.0), (10.0, 11.2), (11.36, 13.24), (13.4, 14.67)], window=(6.1, 9.9)),
})


# --- What stands in the room

def smooth(points, steps=4):
    """Rounds off a spun outline: a curve through its points, leaving the flat foot and the sharp ends alone."""
    out = [points[0]]
    for i in range(1, len(points) - 2):
        p = [points[max(1, i - 1)], points[i], points[i + 1], points[min(len(points) - 2, i + 2)]]
        for k in range(steps):
            t = k / steps
            out.append([round(max(0, 0.5 * (2 * p[1][c] + (p[2][c] - p[0][c]) * t + (2 * p[0][c] - 5 * p[1][c] + 4 * p[2][c] - p[3][c]) * t * t + (3 * p[1][c] - p[0][c] - 3 * p[2][c] + p[3][c]) * t ** 3)), 5) for c in (0, 1)])
    return out + points[-2:]


def urn(points, mat, y=0.0, rings=(), sides=28):
    return [lathe(smooth(points), 0, y, 0, mat, sides=sides)] + [lathe([[r, 0], [r + 0.004, 0.004], [r, 0.008]], 0, y + at, 0, GOLD, sides=sides) for r, at in rings]


def low_table():
    w, d, h = 1.15, 0.62, 0.44
    ring = lambda s, y, thick, mat: oval(w * s, d * s, thick, 0, y - d * s / 2, 0, mat, turn=[90, 0, 0], n=40)
    parts = [ring(1.0, h - 0.014, 0.028, STONE), ring(0.93, h - 0.058, 0.06, WHITE), ring(0.937, h - 0.08, 0.006, GOLD), ring(0.5, 0.13, 0.02, WHITE)]
    for x in (-0.34, 0.34):
        for z in (-0.17, 0.17):
            parts += leg(h - 0.05, x, z, 1.1)
    return parts + [hit(w * 0.9, h, d * 0.8, 0, 0, 0)]


def desk():
    w, d, h = 1.3, 0.62, 0.76
    parts = [p for x in (-1, 1) for z in (-1, 1) for p in leg(h - 0.04, x * (w / 2 - 0.05), z * (d / 2 - 0.05), 1.35)]
    parts += [b(w, 0.03, d, 0, h - 0.03, 0, WHITE, r=0.012), b(w - 0.16, 0.003, d - 0.16, 0, h - 0.001, 0, QUILT), b(w + 0.006, 0.007, d + 0.006, 0, h - 0.036, 0, GOLD),
              b(w - 0.06, 0.12, 0.02, 0, h - 0.16, -d / 2 + 0.05, WHITE), b(w - 0.06, 0.015, d - 0.06, 0, h - 0.165, 0, WHITE),
              *[b(0.02, 0.12, d - 0.08, x * (w / 2 - 0.04), h - 0.16, 0, WHITE) for x in (-1, 1)], b(0.05, 0.12, d - 0.08, 0, h - 0.16, 0, WHITE)]
    for i in range(2): # A line of gilt round the leather.
        s = 0.012 * i
        parts += [b(w - 0.2 - 2 * s, 0.002, 0.004, 0, h + 0.002, z * (d / 2 - 0.1 - s), GOLD) for z in (-1, 1)] + [b(0.004, 0.002, d - 0.2 - 2 * s, x * (w / 2 - 0.1 - s), h + 0.002, 0, GOLD) for x in (-1, 1)]
    # An inkwell, and a quill that has never been cut.
    parts += [lathe([[0, 0], [0.035, 0], [0.036, 0.02], [0.022, 0.036], [0.024, 0.044], [0.014, 0.044], [0.014, 0.03], [0, 0.03]], 0.3, h, -0.12, STONE, sides=20), cyl(0.026, 0.002, 0.3, h + 0.037, -0.12, "#14161c r0.1"),
              tube([[0, 0.02, 0], [0.012, 0.09, -0.006], [0.036, 0.19, -0.014], [0.07, 0.27, -0.018]], 0.0018, "#f4f2ea r0.7", 0.3, h, -0.12, sides=5),
              prism([[0, 0], [0.012, 0.03], [0.02, 0.1], [0.012, 0.16], [0.002, 0.175], [-0.007, 0.15], [-0.009, 0.05]], 0.0015, 0.322, h + 0.12, -0.13, "#f4f2ea r0.8", turn=[0, 0, -20])]
    return parts + [hit(w, 0.2, d, 0, h - 0.2, 0), *[hit(0.08, h - 0.2, d, x * (w / 2 - 0.05), 0, 0) for x in (-1, 1)]]


def clock():
    parts = [b(0.22, 0.03, 0.15, 0, 0, 0, STONE, r=0.008), b(0.19, 0.012, 0.125, 0, 0.03, 0, GOLD), b(0.15, 0.1, 0.1, 0, 0.042, 0, WHITE, r=0.008), b(0.17, 0.014, 0.115, 0, 0.14, 0, STONE, r=0.005),
             b(0.18, 0.1, 0.18, 0, 0.185, 0, WHITE, shape="cylinder", turn=[90, 0, 0]), b(0.186, 0.01, 0.186, 0, 0.23, 0.048, GOLD, shape="cylinder", turn=[90, 0, 0]),
             b(0.158, 0.006, 0.158, 0, 0.232, 0.053, "#f6f6f0 r0.4", shape="cylinder", turn=[90, 0, 0])]
    parts += [lathe([[0, 0], [0.026, 0], [0.014, 0.012], [0.03, 0.04], [0.032, 0.056], [0.018, 0.068], [0.02, 0.074], [0.006, 0.09], [0, 0.1]], 0, 0.318, 0, GOLD, sides=18)]
    parts += [sph(0.014, 0.05, 0.012, x * 0.088, 0.17, 0.045, GOLD, sides=8) for x in (-1, 1)]
    return parts


VASE = [[0, 0], [0.05, 0], [0.052, 0.012], [0.03, 0.03], [0.035, 0.05], [0.075, 0.12], [0.085, 0.18], [0.07, 0.235], [0.04, 0.265], [0.038, 0.28], [0.052, 0.3], [0.046, 0.3], [0.032, 0.28], [0, 0.27]]
PEDESTAL = [[0, 0], [0.17, 0], [0.17, 0.05], [0.15, 0.06], [0.15, 0.09], [0.125, 0.115], [0.12, 0.14], [0.11, 0.95], [0.12, 0.965], [0.115, 0.985], [0.15, 1.02], [0.165, 1.03], [0.165, 1.06], [0, 1.06]]
KINDS.update({
    "wr_suite_low_table": prop(low_table()),
    "wr_suite_desk": prop(desk(), script="white_room/suite_desk"),
    "wr_suite_pedestal": prop([*urn(PEDESTAL, WHITE, rings=((0.123, 0.14), (0.117, 0.955)), sides=32), hit(0.3, 1.06, 0.3, 0, 0, 0)], merge=True),
    "wr_suite_statue": prop([lathe([[0, 0], [0.19, 0], [0.19, 0.05], [0.16, 0.07], [0.13, 0.12], [0.125, 0.3], [0.14, 0.33], [0.17, 0.36], [0.17, 0.4], [0, 0.4]], 0, 0, 0, STONE, sides=32), lathe([[0.128, 0], [0.133, 0.005], [0.128, 0.01]], 0, 0.3, 0, GOLD, sides=32)],
                            models=[model("marble_bust_01", y=0.4, scale=1.75)], script="white_room/suite_remark", merge=True),
    "wr_suite_bust": prop(models=[model("marble_bust_01", scale=1.15)], script="white_room/suite_remark", merge=False),
    "wr_suite_horse": prop(models=[model("horse_statue_01", scale=1.7)], script="white_room/suite_remark", merge=False),
    "wr_suite_vase": prop(urn(VASE, STONE, rings=((0.0305, 0.028), (0.038, 0.268))), script="white_room/suite_vase", merge=True),
    "wr_suite_bowl": prop(urn([[0, 0], [0.045, 0], [0.04, 0.012], [0.06, 0.03], [0.075, 0.07], [0.07, 0.11], [0.062, 0.12], [0.056, 0.115], [0, 0.1]], STONE, rings=((0.07, 0.108),)), script="white_room/suite_vase", merge=True),
    "wr_suite_clock": prop(clock(), script="white_room/suite_clock"),
    "wr_suite_painting": prop([], script="white_room/suite_painting"),
    "wr_suite_mirror": prop([], script="white_room/suite_mirror"),
    "wr_suite_dinner": prop([], script="white_room/suite_dinner"),
    "wr_suite_notebook": prop([], script="white_room/suite_notebook"),
    "wr_suite_books": prop([], script="white_room/suite_books"),
    "wr_suite_spectacles": prop(models=[model("round_spectacles")], script="white_room/suite_remark", merge=False),
    "wr_suite_slippers": prop(models=[model("white_room_slippers", only=["Pair"])], script="white_room/suite_remark", merge=False),
    "wr_suite_cane": prop([], script="white_room/suite_cane"),
    "wr_suite_shawl": prop([], script="white_room/suite_shawl"),
    "wr_suite_medicine": prop([], script="white_room/suite_medicine"),
})
W, D = "wr_dining_chair", "white_room_suite/"

PROPS = [
    P("wall_north", "wr_suite_wall_north", 9.45, 3.3), P("wall_south", "wr_suite_wall_south", 9.45, 14.85, yaw=180),
    P("wall_west", "wr_suite_wall_west", 1.8, 9.075, yaw=90), P("wall_east", "wr_suite_wall_east", 17.1, 9.075, yaw=-90),
    P("mirror", "wr_suite_mirror", 17.03, 8.0, yaw=-90, y=1.7),
    # Dinner.
    P("dining_table", "wr_dining_table", 8.4, 6.0), P("dining_chair", W, 8.4, 5.1), P("dinner", "wr_suite_dinner", 8.4, 6.0, y=0.74, first=1),
    P("console_north", "wr_console", 8.9, 3.53),
    P("vase_north_west", "wr_suite_vase", 8.46, 3.5, y=0.88), P("vase_north_east", "wr_suite_vase", 9.34, 3.5, y=0.88, yaw=130),
    P("painting_dancers", "wr_suite_painting", 8.9, 3.31, y=2.31, work="dancers", long=1.5),
    # Two chairs in the middle of the floor. The capsule stands before the sofa, at (5.4, 12).
    P("sofa", "wr_sofa", 5.2, 14.3, yaw=180), P("armchair_west", "wr_armchair", 7.6, 9.55, yaw=98), P("armchair_east", "wr_armchair", 10.2, 9.55, yaw=-98),
    P("low_table", "wr_suite_low_table", 8.9, 9.4), P("books", "wr_suite_books", 8.5, 9.4, y=0.44, yaw=2), P("bowl", "wr_suite_bowl", 9.22, 9.42, y=0.44, mouth=0.12, tall=0.2),
    P("shawl", "wr_suite_shawl", 10.2, 9.55, yaw=-98, first=2),
    P("painting_music", "wr_suite_painting", 5.2, 14.84, yaw=180, y=2.15, work="music", long=2.0),
    P("painting_see_saw", "wr_suite_painting", 2.9, 14.84, yaw=180, y=2.15, work="see_saw", long=1.85), P("painting_swing", "wr_suite_painting", 7.5, 14.84, yaw=180, y=2.15, work="swing", long=1.85),
    # Around the bed.
    P("nightstand_west", "wr_nightstand", 11.1, 14.6, yaw=180), P("nightstand_east", "wr_nightstand", 14.1, 14.6, yaw=180, text=D + "card"),
    P("lamp_west", "wr_lamp", 11.03, 14.65, y=0.64), P("lamp_east", "wr_lamp", 14.17, 14.65, y=0.64),
    P("medicine", "wr_suite_medicine", 11.24, 14.5, yaw=180, y=0.64, first=2),
    P("slippers", "wr_suite_slippers", 11.15, 13.6, yaw=-75, first=1, prompt="Try on the slippers", size=[0.3, 0.1, 0.32], at=[0, 0.05, 0], noise="museum_cloth",
      lines="They are warm.|They are your size."),
    P("cane", "wr_suite_cane", 10.6, 14.68, yaw=180, first=2),
    P("niche_west", "wr_niche", 9.7, 14.84, yaw=180), P("niche_east", "wr_niche", 15.6, 14.84, yaw=180),
    P("statue_west", "wr_suite_statue", 9.7, 14.66, yaw=172, y=0.62, prompt="Look at the statue", size=[0.5, 1.3, 0.3], at=[0, 0.65, 0], lines="It is a marble statue."),
    P("statue_east", "wr_suite_statue", 15.6, 14.66, yaw=188, y=0.62, prompt="Look at the statue", size=[0.5, 1.3, 0.3], at=[0, 0.65, 0], lines="It is the same statue as the one on the other side of the bed."),
    # The other walls.
    P("console_west", "wr_console", 2.03, 5.6, yaw=90), P("horse", "wr_suite_horse", 2.03, 5.6, yaw=115, y=0.88, prompt="Look at the horse", size=[0.3, 0.38, 0.22], at=[0, 0.19, 0], lines="It is a marble horse."),
    P("painting_vineyard", "wr_suite_painting", 1.81, 5.6, yaw=90, y=2.26, work="vineyard", long=1.75),
    P("pedestal", "wr_suite_pedestal", 2.15, 11.05), P("bust", "wr_suite_bust", 2.15, 11.05, yaw=75, y=1.06, prompt="Look at the bust", size=[0.34, 0.6, 0.34], at=[0, 0.3, 0], lines="It is a marble bust."),
    P("console_east", "wr_console", 16.87, 12.3, yaw=-90), P("clock", "wr_suite_clock", 16.87, 12.3, yaw=-90, y=0.88),
    P("painting_declaration", "wr_suite_painting", 17.09, 12.3, yaw=-90, y=2.26, work="declaration", long=1.65),
    # Letters.
    P("desk", "wr_suite_desk", 15.6, 3.68), P("desk_chair", W, 15.6, 4.42, yaw=180), P("desk_lamp", "wr_lamp", 15.12, 3.52, y=0.76),
    P("notebook", "wr_suite_notebook", 15.58, 3.78, y=0.762, yaw=6), P("directory", "wr_suite_books", 16.02, 3.8, y=0.762, yaw=-14, texts="directory"),
    P("spectacles", "wr_suite_spectacles", 15.38, 3.82, y=0.764, yaw=24, first=1, prompt="Try on the spectacles", size=[0.16, 0.06, 0.14], at=[0, 0.03, 0],
      lines="They are reading glasses."),
]
LIGHTS = [Lt("suite_table", 8.4, 6.0, 2.5, e=0.3, r=3.6, c="#f4f6ff", panel=False)] # The floor alone leaves the tabletop dark.
VIEWS = [
    ("suite_seats", [9.0, 1.5, 7.2], 176, -14, {}),
    ("suite_sofa", [3.4, 1.5, 10.6], 212, -4, {}),
    ("suite_dining", [9.5, 1.45, 7.0], 48, -26, {}),
    ("suite_at_table", [8.4, 1.21, 5.14], 180, -38, {}),
    ("suite_mirror", [13.6, 1.67, 7.2], 262, 0, {}),
    ("suite_window", [18.7, 1.67, 8.4], 90, -4, {}),
    ("suite_bedside", [11.9, 1.5, 12.0], 165, -14, {}),
    ("suite_desk", [15.5, 1.5, 4.7], 0, -38, {}),
    ("suite_clock", [15.4, 1.5, 12.0], 262, -3, {}),
    ("suite_west", [4.8, 1.6, 7.6], 70, -4, {}),
]
