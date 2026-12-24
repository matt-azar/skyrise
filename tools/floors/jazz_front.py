"""The front of the club: the dry goods shop, its stock room, and the foyer with the hat check.

The shop is what it claims to be, only dustier. Its west shelves are a door (`secret_door.gd`),
and the bolt that opens them is the one that is clean. Scripts are in game/props/jazz_club/front/.
"""
import random

from jazz_kit import *

S = "jazz_club/front/"
dice = random.Random(44)
OAK, OAK_DARK, DARK = "jazz_front_oak", "#3a2519 r0.45", WOOD_LOOSE
PAPER = "#e8dfc6 r0.9"
DUST = "#a29a88 r1"
CLOTHS = ["#7f8f74 r0.95", "jazz_front_stripe", "#b98a72 r0.95", "jazz_front_calico", "#d2c3a0 r0.95", "jazz_front_tweed", "#5f7487 r0.95", "jazz_front_gingham", "#96605a r0.95", "jazz_front_ticking", "#c0a35f r0.95", "jazz_front_dots", "#6d5f7a r0.95"]
ROWS, TALL = [0.13, 0.84, 1.55], 2.3
PROPS = {}


def around(n, r):
    return [[math.cos(2 * math.pi * i / n) * r, math.sin(2 * math.pi * i / n) * r] for i in range(n + 1)]


def flat_bolt(w, h):
    """The end of a bolt of cloth: flat, with round edges."""
    r, pts = min(w, h) / 2, []
    for side in (1, -1):
        for i in range(5):
            a = side * (-math.pi / 2 + math.pi * i / 4)
            pts.append([side * (w / 2 - r) + side * math.cos(a) * r, r + math.sin(a) * r])
    return pts


# --- The shop's shelves

def upright(w, seed):
    """Shelves of bolts standing on end, to match the ones that swing. The origin is at the middle of the back."""
    r, d = random.Random(seed), 0.28
    parts = [s(0.028, TALL, d, side * (w / 2 - 0.014), 0, d / 2, OAK) for side in (-1, 1)] + [s(w, TALL, 0.02, 0, 0, 0.01, OAK), b(w, 0.12, d - 0.02, 0, 0.01, d / 2, OAK), hit(w, TALL, d - 0.03, 0, 0, d / 2)]
    parts += [b(w - 0.05, 0.022, d - 0.01, 0, y - 0.022, d / 2, OAK) for y in [*ROWS, TALL - 0.001]]
    parts += [b(w - 0.06, 0.0012, 0.05, 0, y, d - 0.03, DUST) for y in ROWS]
    n = round((w - 0.056) / 0.123)
    for row, y in enumerate(ROWS):
        for i in range(n):
            if r.random() < 0.05:
                continue
            x, z = -w / 2 + 0.028 + (i + 0.5) * (w - 0.056) / n, 0.158 + r.choice([0, -0.012, -0.024])
            tall = r.choice([0.64, 0.64, 0.6])
            mat = CLOTHS[(i * 5 + row * 3 + seed) % len(CLOTHS)]
            for shape, h, y0, m in (((0.112, 0.2), tall, y, mat), ((0.1, 0.19), 0.004, y + tall, DUST)):
                parts.append(prism(flat_bolt(*shape), h, x, y0 + h / 2 - 0.1, z, m, turn=[-90, 0, 0]))
            parts.append(b(0.045, 0.055, 0.0012, x, y + 0.075, z + 0.1002, PAPER))
    return prop(parts)


PROPS["jazz_front_shelves_north"] = upright(1.62, 3)
PROPS["jazz_front_shelves_south"] = upright(1.32, 8)
PROPS["jazz_front_cornice"] = prop([*[b(0.06, TALL, 0.1, x, 0, 0.05, OAK) for x in (0.385, -0.68)], s(4.06, 0.05, 0.32, 0, TALL + 0.004, 0.16, OAK), b(4.06, 0.14, 0.27, 0, TALL + 0.054, 0.135, OAK), b(4.1, 0.03, 0.31, 0, TALL + 0.194, 0.155, OAK), b(4.12, 0.02, 0.35, 0, TALL + 0.224, 0.17, OAK),
                                    b(1.7, 0.09, 0.006, 0, TALL + 0.08, 0.272, NAVY, r=0.002)])
PROPS["jazz_front_secret_door"] = prop([], script=S + "secret_door")
PROPS["jazz_front_scrape"] = prop([tube([[math.cos(math.radians(a)) * 1.04, -0.003, math.sin(math.radians(a)) * 1.04] for a in range(0, 141, 8)], 0.005, "#5b4433 r1", sides=4), tube([[math.cos(math.radians(a)) * 1.015, -0.002, math.sin(math.radians(a)) * 1.015] for a in range(6, 128, 8)], 0.0035, "#5b4433 r1", sides=4)])


def wall_unit():
    """Behind the counter: drawers below, bolts lying in heaps above."""
    w, parts = 5.24, []
    parts += [s(w, 0.1, 0.3, 0, 0, 0.15, OAK), hit(w, 0.74, 0.31, 0, 0.1, 0.155), b(w, 0.72, 0.02, 0, 0.09, 0.02, OAK), s(w + 0.04, 0.04, 0.38, 0, 0.805, 0.19, OAK), hit(w, 1.62, 0.27, 0, 0.845, 0.135)]
    parts += [b(0.03, 0.72, 0.32, x, 0.09, 0.16, OAK) for x in (-w / 2 + 0.015, w / 2 - 0.015)]
    parts += [b(0.012, 0.7, 0.318, -2.6 + i * 5.2 / 7, 0.1, 0.159, OAK) for i in range(1, 7)] + [b(5.2, 0.012, 0.318, 0, 0.444, 0.159, OAK)]
    parts.append(b(w, 1.62, 0.02, 0, 0.845, 0.01, OAK))
    cols = 7
    parts += [b(0.026, 1.6, 0.29, -w / 2 + 0.013 + i * (w - 0.026) / cols, 0.845, 0.145, OAK) for i in range(cols + 1)]
    ys = [0.846, 1.25, 1.655, 2.06]
    parts += [b(w - 0.03, 0.022, 0.28, 0, y - 0.022, 0.14, OAK) for y in ys[1:]]
    parts += [s(w + 0.04, 0.05, 0.34, 0, 2.46, 0.17, OAK), b(w + 0.1, 0.03, 0.38, 0, 2.51, 0.19, OAK)]
    pitch = (w - 0.026) / cols
    for c in range(cols):
        for k, y in enumerate(ys):
            x0, n = -w / 2 + 0.013 + (c + 0.5) * pitch, dice.choice([3, 4, 4, 5])
            if (c, k) == (3, 1): # One shelf holds boxes of notions.
                for i in range(5):
                    parts += [b(0.13, 0.16, 0.19, x0 - 0.28 + i * 0.14, y, 0.15, ["#2b3a63 r0.8", "#a8483a r0.8", "#c7b182 r0.8"][i % 3], r=0.004), b(0.09, 0.06, 0.001, x0 - 0.28 + i * 0.14, y + 0.06, 0.2455, PAPER)]
                continue
            for i in range(n):
                h = 0.072
                long, mat = pitch - 0.1 - dice.uniform(0, 0.05), CLOTHS[(c * 4 + k * 7 + i * 3) % len(CLOTHS)]
                parts.append(prism(flat_bolt(0.2, h - 0.004), long, x0 + dice.uniform(-0.015, 0.015), y + i * h, 0.165 + dice.uniform(-0.02, 0.012), mat, turn=[0, 90, 0]))
            parts.append(b(pitch - 0.16, 0.003, 0.17, x0, y + n * 0.072 - 0.004, 0.16, DUST))
    return prop(parts)


PROPS["jazz_front_wall_unit"] = wall_unit()
PROPS["jazz_front_drawers"] = prop([], script=S + "drawers")


def counter():
    w, d, h, parts = 5.2, 0.56, 0.9, []
    case = 0.95 # Half the width of the glass front.
    parts += [s(w, 0.09, d - 0.1, 0, 0, 0, OAK_DARK), s(w + 0.05, 0.04, d + 0.06, 0, h, 0, OAK), b(w + 0.02, 0.025, d + 0.02, 0, h - 0.025, 0, OAK)]
    for side in (-1, 1):
        long = w / 2 - case
        mid = side * (case + long / 2)
        parts.append(s(long, h - 0.09, d, mid, 0.09, 0, OAK))
        for i in range(3):
            x = mid + (i - 1) * long / 3
            parts += [b(long / 3 - 0.09, 0.56, 0.014, x, 0.2, d / 2 + 0.005, OAK, r=0.005), b(long / 3 - 0.2, 0.44, 0.02, x, 0.26, d / 2 + 0.012, OAK, r=0.008)]
    parts += [hit(case * 2, h - 0.09, d, 0, 0.09, 0), b(case * 2, 0.03, d, 0, 0.09, 0, OAK), b(case * 2, h - 0.09, 0.02, 0, 0.09, -d / 2 + 0.01, OAK), b(case * 2, 0.012, d - 0.06, 0, 0.5, -0.01, OAK), b(0.03, 0.78, 0.03, 0, 0.11, d / 2 - 0.015, OAK)]
    for i in range(18): # Spools below, folded lengths and hat ribbons above.
        x = -0.86 + i * 0.1012
        tint = ["#d9694f r0.8", "#22305c r0.8", "#e6dabd r0.8", "#6f8a6a r0.8", "#c7a052 r0.8", "#6d3d4a r0.8"]
        for row in range(2):
            z = 0.14 - row * 0.13
            parts += [cyl(0.05, 0.07, x, 0.13, z, tint[(i * 5 + row * 2) % 6]), cyl(0.058, 0.008, x, 0.12, z, "#d2b484 r0.8"), cyl(0.058, 0.008, x, 0.2, z, "#d2b484 r0.8")]
    for i in range(6):
        x = -0.75 + i * 0.3
        for k in range(3):
            parts.append(b(0.22, 0.03, 0.26, x, 0.513 + k * 0.031, 0.02, CLOTHS[(i * 3 + k * 5 + 1) % 13], r=0.01))
    parts.append(b(case * 2 - 0.02, 0.76, 0.005, 0, 0.12, d / 2 - 0.004, "glass"))
    parts += [b(0.94, 0.003, 0.022, 0.05, h + 0.04, 0.293, BRASS_PAINT)] # The rule: a yard, in eighths.
    parts += [b(0.0018 if i % 9 else 0.003, 0.0008, 0.006 if i % 9 else 0.018, -0.42 + i * 0.914 / 36, h + 0.043, 0.299 if i % 9 else 0.293, BLACK) for i in range(37)]
    return prop(parts)


PROPS["jazz_front_counter"] = counter()
PROPS["jazz_front_cutting"] = prop([], script=S + "cutting")
PROPS["jazz_front_wrapping"] = prop([cyl(0.13, 0.6, 0, 0.05, -0.2, KRAFT := "#a9804f r0.9", turn=[0, 0, 90]) | {"at": [0, -0.235, -0.2]}, *[b(0.02, 0.17, 0.12, x, 0, -0.2, IRON, r=0.006) for x in (-0.33, 0.33)], b(0.62, 0.012, 0.02, 0, 0.1, -0.125, IRON),
    lathe([[0, 0], [0.05, 0], [0.05, 0.01], [0.012, 0.014], [0.012, 0.03], [0.045, 0.05], [0.052, 0.08], [0.045, 0.11], [0.01, 0.13], [0, 0.131]], 0.42, 0, 0.0, "#e2d6b4 r0.95", sides=16)], script=S + "wrapping")
PROPS["jazz_front_bell"] = prop([], script=S + "bell")
PROPS["jazz_front_spinner"] = prop([], script=S + "spinner")
PROPS["jazz_front_cash_carrier"] = prop([], script=S + "cash_carrier")
PROPS["jazz_front_clock"] = prop([], script=S + "clock")
PROPS["jazz_front_calendar"] = prop([], script=S + "calendar")
PROPS["jazz_front_street_door"] = prop([], script=S + "street_door")
PROPS["jazz_front_picture"] = prop([], script=S + "picture")


def sewing():
    parts = []
    top = 0.74
    parts += [s(0.92, 0.035, 0.44, 0, top, 0, OAK), hit(0.92, 0.72, 0.3, 0, 0, -0.05)]
    for side in (-1, 1): # Iron legs, all scrolls, and drawers over them.
        x = side * 0.34
        for z in (-0.17, 0.17):
            parts.append(tube([[x, 0.02, z], [x, 0.2, z * 0.75], [x, 0.42, z * 0.5], [x, 0.6, z * 0.8], [x, 0.74, z]], 0.012, IRON))
        parts += [b(0.03, 0.03, 0.44, x, 0, 0, IRON), b(0.025, 0.02, 0.24, x, 0.4, 0, IRON)]
        for a in (-1, 1):
            parts.append(tube([[x, 0.1 + 0.1 * p[1] + 0.1, a * 0.055 + p[0] * 0.05] for p in around(12, 1)], 0.006, IRON, sides=6))
        parts += [b(0.2, 0.1, 0.36, side * 0.36, top - 0.1, 0, OAK), b(0.17, 0.075, 0.008, side * 0.36, top - 0.088, 0.183, OAK, r=0.003), sph(0.018, 0.018, 0.018, side * 0.36, top - 0.06, 0.193, BRASS_PAINT, 8)]
    parts += [b(0.7, 0.02, 0.03, 0, 0.16, -0.12, IRON), tube([[0.3 + 0.0, 0.32 + p[0] * 0.16, p[1] * 0.16] for p in around(24, 1)], 0.01, IRON, sides=6)]
    parts += [tube([[0.3, 0.32, 0], [0.3, 0.32 + p[0] * 0.16, p[1] * 0.16]], 0.006, IRON, sides=6) for p in around(6, 1)[:6]]
    parts += [tube([[0.302, 0.4, -0.13], [0.262, 0.9, -0.085]], 0.004, OXHIDE, sides=5), tube([[0.302, 0.4, 0.13], [0.262, 0.9, 0.045]], 0.004, OXHIDE, sides=5)]
    # The head: a bed, a pillar, an arm and a face plate, black with gold lines.
    y = top + 0.035
    parts += [b(0.38, 0.03, 0.17, 0.06, y - 0.017, 0, BLACK, r=0.008), b(0.09, 0.006, 0.05, -0.09, y + 0.008, 0, NICKEL, r=0.002)]
    parts += [lathe([[0, 0], [0.05, 0], [0.046, 0.05], [0.036, 0.12], [0.042, 0.2], [0, 0.21]], 0.19, y + 0.01, -0.02, BLACK, sides=18), tube([[0.21, y + 0.17, -0.02], [0.1, y + 0.175, -0.02], [0, y + 0.172, -0.02], [-0.09, y + 0.158, -0.01]], 0.034, BLACK, sides=14)]
    parts += [b(0.05, 0.13, 0.05, -0.095, y + 0.075, -0.008, BLACK, r=0.014), b(0.042, 0.1, 0.004, -0.095, y + 0.09, 0.0185, NICKEL, r=0.0015), b(0.012, 0.06, 0.012, -0.09, y + 0.022, -0.008, NICKEL)]
    for k in range(3):
        parts.append(tube([[0.16 - k * 0.075, y + 0.2, 0.0], [0.13 - k * 0.075, y + 0.192, 0.012], [0.1 - k * 0.075, y + 0.2, 0.0]], 0.0018, BRASS_PAINT, sides=5))
    parts += [b(0.3, 0.0012, 0.002, 0.06, y + 0.013, 0.072, BRASS_PAINT), b(0.3, 0.0012, 0.002, 0.06, y + 0.013, -0.072, BRASS_PAINT), cyl(0.012, 0.05, 0.05, y + 0.2, -0.02, NICKEL)]
    parts += [b(0.13, 0.004, 0.06, -0.34, top + 0.036, 0.1, "#efe8d8 r0.95"), b(0.05, 0.02, 0.05, 0.37, top + 0.035, 0.12, "#a8483a r0.9", r=0.01)]
    return prop(parts, script=S + "sewing_machine")


PROPS["jazz_front_sewing"] = sewing()


def stool(h, seat=OXHIDE, metal=None):
    legs = metal or OAK
    parts = [lathe([[0, 0], [0.15, 0], [0.17, 0.012], [0.17, 0.035], [0.14, 0.05], [0, 0.054]], 0, h - 0.05, 0, seat), lathe([[0, 0], [0.172, 0], [0.172, 0.014], [0, 0.014]], 0, h - 0.06, 0, legs)]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        parts.append(tube([[math.cos(a) * 0.19, 0, math.sin(a) * 0.19], [math.cos(a) * 0.11, h - 0.05, math.sin(a) * 0.11]], 0.013, legs))
    parts.append(tube([[p[0], h * 0.33, p[1]] for p in around(20, 0.168)], 0.009, metal or OAK, sides=6))
    return prop([*parts, hit(0.3, h, 0.3, 0, 0, 0)], seats=[{"at": [0, rn(h), 0], "size": [0.42, rn(h + 0.12), 0.42]}])


PROPS["jazz_front_stool"] = stool(0.5)
PROPS["jazz_front_tall_stool"] = stool(0.68, "#7a2f2a r0.6", IRON)
PROPS["jazz_front_dress_form"] = prop([lathe([[0, 0], [0.05, 0], [0.05, 0.03], [0.02, 0.05], [0.02, 0.8], [0, 0.8]], 0, 0.06, 0, OAK, sides=14), hit(0.34, 1.6, 0.3, 0, 0, 0),
    *[tube([[0, 0.17, 0], [math.sin(a) * 0.12, 0.13, math.cos(a) * 0.12], [math.sin(a) * 0.2, 0.03, math.cos(a) * 0.2], [math.sin(a) * 0.25, 0.015, math.cos(a) * 0.25]], 0.016, OAK) for a in (0.3, 2.4, 4.5)]], script=S + "dress_form")

LEAN = 14
PROPS["jazz_front_pattern_desk"] = prop([hit(0.72, 0.95, 0.4, 0, 0, 0), *[b(0.05, 0.86, 0.05, x, 0, z, OAK) for x in (-0.32, 0.32) for z in (-0.17, 0.17)], b(0.64, 0.12, 0.34, 0, 0.8, 0, OAK), b(0.74, 0.024, 0.5, 0, 0.94, 0.02, OAK, turn=[LEAN, 0, 0]), b(0.74, 0.04, 0.02, 0, 0.885, 0.262, OAK, turn=[LEAN, 0, 0]),
    b(0.6, 0.02, 0.3, 0, 0.3, 0, OAK), *[b(0.2, 0.03 + 0.01 * (i % 2), 0.26, -0.18 + 0.02 * (i % 3), 0.32 + i * 0.036, 0, ["#7a3a2c r0.8", "#2b3a63 r0.8", "#6f7a58 r0.8", "#a98a58 r0.8"][i % 4]) for i in range(5)],
    *[b(0.16, 0.2, 0.012, 0.13 + (i % 3) * 0.012, 0.32, -0.1 + i * 0.022, ["#e2d3ae r0.9", "#d8c49a r0.9"][i % 2], turn=[-8, 0, 0]) for i in range(8)]])
PROPS["jazz_front_pattern_book"] = prop([], script=S + "pattern_book")
PROPS["jazz_front_remnants"] = prop([s(0.95, 0.02, 0.4, 0, 0.3, 0, OAK), hit(0.95, 0.78, 0.4, 0, 0, 0), *[b(0.95, 0.12, 0.018, 0, 0.66, z, OAK) for z in (-0.19, 0.19)], *[b(0.018, 0.12, 0.38, x, 0.66, 0, OAK) for x in (-0.466, 0.466)], b(0.93, 0.02, 0.36, 0, 0.6, 0, OAK),
    *[b(0.045, 0.78, 0.045, x, 0, z, OAK) for x in (-0.45, 0.45) for z in (-0.17, 0.17)],
    *[b(0.2, 0.05, 0.28, -0.34 + (i % 4) * 0.225 + dice.uniform(-0.01, 0.01), 0.62 + (i // 4) * 0.05, dice.uniform(-0.02, 0.02), CLOTHS[(i * 5 + 2) % 13], r=0.016, turn=[0, dice.uniform(-9, 9), 0]) for i in range(11)],
    *[prism(flat_bolt(0.18, 0.09), 0.36, -0.25 + i * 0.25, 0.32, 0, CLOTHS[(i * 4 + 5) % 13]) for i in range(3)], b(0.24, 0.11, 0.004, 0, 0.68, 0.201, PAPER)])


def pendant(kind):
    if kind == "shop":
        return prop([lathe([[0, 0], [0.06, 0], [0.05, 0.03], [0, 0.035]], 0, -0.035, 0, BRASS_PAINT, sides=16), cyl(0.014, 0.6, 0, -0.62, 0, BRASS_PAINT), lathe([[0, 0], [0.055, 0], [0.06, 0.05], [0.02, 0.08], [0, 0.08]], 0, -0.66, 0, BRASS_PAINT, sides=16),
                     lathe([[0, 0], [0.06, 0.008], [0.13, 0.05], [0.155, 0.11], [0.14, 0.165], [0.09, 0.2], [0.055, 0.21]], 0, -0.86, 0, "#fff0d0 g1.1", sides=24)])
    rings = [lathe([[r - 0.02, 0], [r, 0], [r + 0.012, h], [r - 0.008, h], [r - 0.02, 0]], 0, y, 0, "#f3dcc0 g0.95", sides=28) for r, h, y in ((0.28, 0.07, -0.5), (0.2, 0.07, -0.58), (0.12, 0.08, -0.67))]
    return prop([*rings, *[lathe([[r - 0.024, 0], [r + 0.02, 0], [r + 0.02, 0.012], [r - 0.024, 0.012]], 0, y, 0, COPPER_PAINT, sides=28) for r, y in ((0.28, -0.43), (0.2, -0.51), (0.12, -0.59))],
                 cyl(0.02, 0.46, 0, -0.46, 0, COPPER_PAINT), lathe([[0, 0], [0.09, 0], [0.07, 0.03], [0, 0.035]], 0, -0.035, 0, COPPER_PAINT), sph(0.05, 0.05, 0.05, 0, -0.71, 0, COPPER_PAINT, 12), *[b(0.56, 0.008, 0.012, 0, -0.425, 0, COPPER_PAINT, turn=[0, a, 0]) for a in (0, 60, 120)]])


PROPS["jazz_front_pendant"], PROPS["jazz_front_chandelier"] = pendant("shop"), pendant("club")


def shop_trim():
    """Wainscot on the north and east walls, and a molding below the ceiling. Origin at the middle of the shop's floor."""
    parts, cz = [], 3.45
    def board(x0, x1, face): # Along x on the north wall, or along z on the east wall.
        n = max(round((x1 - x0) / 0.62), 1)
        long = (x1 - x0) / n
        for i in range(n):
            m = x0 + (i + 0.5) * long
            for w, h, d, y in ((long, 0.95, 0.018, 0.0), (long - 0.13, 0.62, 0.03, 0.18)):
                parts.append(b(w, h, d, m, y, 1.4 + d / 2 - cz, OAK, r=0.004 if d > 0.02 else None) if face == "n" else b(d, h, w, 4.9 - d / 2, y, m - cz, OAK, r=0.004 if d > 0.02 else None))
        parts.append(b(x1 - x0, 0.03, 0.05, (x0 + x1) / 2, 0.95, 1.4 + 0.025 - cz, OAK) if face == "n" else b(0.05, 0.03, x1 - x0, 4.875, 0.95, (x0 + x1) / 2 - cz, OAK))
    board(-4.55, -0.78, "n"); board(0.78, 4.88, "n"); board(1.42, 3.05, "e"); board(4.15, 5.48, "e")
    for w, h, y in ((0.05, 0.05, 3.43), (0.09, 0.06, 3.48), (0.14, 0.04, 3.54)):
        parts += [b(9.8, h, w, 0, y, z, "#d9caa6 r0.7") for z in (1.4 + w / 2 - cz, 5.5 - w / 2 - cz)] + [b(w, h, 4.1, x, y, 0, "#d9caa6 r0.7") for x in (-4.9 + w / 2, 4.9 - w / 2)]
    return prop(parts)


PROPS["jazz_front_shop_trim"] = shop_trim()


# --- The foyer

def deco_panel(w, h, x, y, z, lines=3):
    parts = [b(w, h, 0.02, x, y, z + 0.01, "jazz_velvet")]
    for i in range(lines):
        k = 0.03 + i * 0.035
        parts += [b(0.008, h - 2 * k, 0.006, x + s_ * (w / 2 - k), y + k, z + 0.022, COPPER_PAINT) for s_ in (-1, 1)] + [b(w - 2 * k, 0.008, 0.006, x, yy, z + 0.022, COPPER_PAINT) for yy in (y + k, y + h - k)]
    return parts


def foyer_trim():
    """Lacquer dado with copper lines, a blue panel over the core's cream wall, and a stepped molding. Origin at the middle of the floor."""
    cx, cz, parts = -9.5, 3.45, []
    parts.append(b(2.9, 3.6, 0.02, -6.55 - cx, 0, 1.4 + 0.01 - cz, WALL))
    def dado(a, c, side):
        long, mid = c - a, (a + c) / 2
        for w, h, d, y, m in ((long, 0.98, 0.02, 0, "#0d1328 r0.22"), (long, 0.025, 0.05, 0.98, COPPER_PAINT), (long, 0.012, 0.028, 0.86, COPPER_PAINT), (long, 0.012, 0.028, 0.83, COPPER_PAINT), (long, 0.1, 0.03, 0, BLACK)):
            if side in "ns":
                parts.append(b(w, h, d, mid - cx, y, (1.4 + (0.02 if side == "n" and a > -8.05 else 0) + d / 2 if side == "n" else 5.5 - d / 2) - cz, m))
            else:
                parts.append(b(d, h, w, -5.1 - d / 2 - cx, y, mid - cz, m))
        for i in range(max(int(long / 0.5), 1)): # Fluting.
            m = a + (i + 0.5) * long / max(int(long / 0.5), 1)
            for k in (-1, 0, 1):
                size, at = (0.012, 0.66, 0.008), m + k * 0.03
                parts.append(b(*size, at - cx, 0.13, (1.4 + (0.02 if side == "n" and a > -8.05 else 0) + 0.024 if side == "n" else 5.5 - 0.024) - cz, COPPER_PAINT) if side in "ns" else b(0.008, 0.66, 0.012, -5.124 - cx, 0.13, at - cz, COPPER_PAINT))
    dado(-8.0, -5.12, "n"); dado(-10.05, -8.02, "n"); dado(-12.28, -11.95, "n"); dado(-12.28, -10.45, "s"); dado(-8.55, -5.12, "s"); dado(1.42, 3.05, "e"); dado(4.15, 5.48, "e")
    for w, d, m in ((0.24, 0.05, WALL), (0.13, 0.062, BLACK), (0.1, 0.066, WALL)): # A pilaster over the joint in the north wall.
        parts.append(b(w, 3.4, d, -8.0 - cx, 0, 1.4 + d / 2 - cz, m))
    parts += [b(0.008, 3.1, 0.004, x - cx, 0.14, 1.468 - cz, COPPER_PAINT) for x in (-8.025, -7.975)]
    for w, h, y, m in ((0.03, 0.03, 3.3, COPPER_PAINT), (0.06, 0.1, 3.38, IVORY), (0.12, 0.07, 3.48, IVORY), (0.18, 0.05, 3.55, IVORY)):
        parts += [b(8.8, h, w, 0, y, z, m) for z in (1.4 + w / 2 - cz, 5.5 - w / 2 - cz)] + [b(w, h, 4.1, x, y, 0, m) for x in (-13.9 + w / 2 - cx, -5.1 - w / 2 - cx)]
    for x, w, z, face in ((-9.5, 1.8, 5.5, -1), (-11.0, 1.8, 1.4, 1)): # Stepped frames around the ways to the hall and the gallery.
        for k, (g, d, m) in enumerate(((0.05, 0.05, BLACK), (0.1, 0.035, COPPER_PAINT), (0.16, 0.022, BLACK))):
            parts += [b(0.05, 2.5 + g, d, x + sx * (w / 2 + g - 0.025) - cx, 0, z + face * d / 2 - cz, m) for sx in (-1, 1)] + [b(w + 2 * g, 0.05, d, x - cx, 2.5 + g - 0.05, z + face * d / 2 - cz, m)]
    return prop(parts)


PROPS["jazz_front_foyer_trim"] = foyer_trim()
PROPS["jazz_front_runner"] = prop([b(6.6, 0.006, 1.2, 0, 0, 0, "#161d3c r1"), *[b(6.5, 0.0015, 0.03, 0, 0.006, z, COPPER) for z in (-0.54, 0.54)], *[b(6.42, 0.0015, 0.012, 0, 0.006, z, "#a8604a r1") for z in (-0.48, 0.48)],
    *[prism([[-0.16, 0], [0, 0.13], [0.16, 0], [0, -0.13]], 0.0015, -3.0 + i * 0.6, 0.006, 0, "#a8604a r1", turn=[-90, 0, 0]) for i in range(11)], *[prism([[-0.1, 0], [0, 0.08], [0.1, 0], [0, -0.08]], 0.0025, -3.0 + i * 0.6, 0.006, 0, "#161d3c r1", turn=[-90, 0, 0]) for i in range(11)],
    *[b(0.02, 0.0015, 0.94, x, 0.006, 0, "#b98f5e r1") for x in (-3.2, 3.2)], *[b(0.05, 0.003, 0.006, sx * 3.325, 0, -0.58 + i * 0.03, "#b98f5e r1") for sx in (-1, 1) for i in range(40)]])


def hat_check():
    """The rack of 44 pigeonholes, the counter, and the post at its south end."""
    w, d, parts = 3.58, 0.34, []
    rows = [0.6, 0.98, 1.36, 1.74, 2.12]
    parts += [s(w, 0.56, d, 0, 0, d / 2, "#0d1328 r0.22"), b(w, 1.6, 0.02, 0, 0.56, 0.01, "#1a1512 r0.8"), hit(w, 1.6, 0.24, 0, 0.56, 0.12)]
    parts += [b(0.018, 1.56, d, -1.76 + i * 0.32, 0.58, d / 2, DARK) for i in range(12)]
    parts += [b(w - 0.04, 0.022, d - 0.004, 0, y - 0.022, d / 2, DARK) for y in rows]
    parts += [b(w - 0.03, 0.036, 0.012, 0, y - 0.036, d + 0.006, "#cbb27c r0.4 m0.5") for y in rows[:4]]
    parts += [s(w + 0.06, 0.05, d + 0.04, 0, 2.12, d / 2 + 0.02, DARK), b(w + 0.02, 0.05, d, 0, 2.17, d / 2, COPPER_PAINT), b(w + 0.1, 0.03, d + 0.06, 0, 2.22, d / 2 + 0.03, DARK)]
    for i in range(5): # Cupboards below.
        x = -1.43 + i * 0.715
        parts += [b(0.66, 0.46, 0.014, x, 0.06, d + 0.007, "#111a38 r0.25", r=0.004), b(0.56, 0.36, 0.006, x, 0.11, d + 0.017, "#18234a r0.25", r=0.002), b(0.02, 0.09, 0.02, x + 0.27, 0.25, d + 0.022, COPPER_PAINT)]
    z, y = 1.38, 1.02 # The counter.
    for x, long in ((0.33, 2.9), (-2.08, 0.46)):
        parts += [s(long, y - 0.08, 0.38, x, 0.08, z, "#0d1328 r0.22"), s(long, 0.08, 0.32, x, 0, z, BLACK), s(long + 0.03, 0.04, 0.47, x, y, z, DARK), b(long + 0.035, 0.016, 0.475, x, y + 0.006, z, COPPER_PAINT)]
        n = round(long / 0.48)
        for i in range(n):
            m = x - long / 2 + (i + 0.5) * long / n
            for k in range(3): # Fans of copper on the front.
                parts.append(tube([[p[0] * (0.2 - k * 0.055), max(p[1], 0) * (0.62 - k * 0.17), 0] for p in [[math.cos(math.pi * j / 14), math.sin(math.pi * j / 14)] for j in range(15)]], 0.006, COPPER_PAINT, x=m, y=0.2, z=z + 0.192, sides=6))
            parts.append(b(0.4, 0.012, 0.008, m, 0.19, z + 0.193, COPPER_PAINT))
            parts.append(b(0.012, 0.86, 0.008, m + long / n / 2, 0.1, z + 0.193, COPPER_PAINT))
    parts.append(b(0.4, 0.008, 0.34, 0.1, y + 0.04, z, "#111a38 r0.4 m0.3", r=0.003)) # The tray, lined in blue.
    return prop(parts, script=S + "hat_check")


PROPS["jazz_front_hat_check"] = hat_check()
PROPS["jazz_front_half_door"] = prop([], script=S + "half_door")
PROPS["jazz_front_coats"] = prop([cyl(0.028, 1.24, 0, 1.13, 0, COPPER_PAINT, turn=[0, 0, 90]), *[tube([[x, 1.75, 0], [x, 1.75, -0.27]], 0.012, COPPER_PAINT) for x in (-0.6, 0.6)], *[lathe([[0, 0], [0.04, 0], [0.04, 0.012], [0, 0.012]], x, 1.744, -0.28, COPPER_PAINT, sides=14, turn=[90, 0, 0]) for x in (-0.6, 0.6)],
    hit(1.2, 1.1, 0.12, 0, 0.6, -0.12), b(1.16, 0.02, 0.24, 0, 1.92, -0.15, DARK), *[b(0.26, 0.17, 0.2, -0.42 + i * 0.3, 1.94, -0.15, ["#2b3a63 r0.8", "#c7b182 r0.8", "#7a3a3a r0.8", "#d9cdb0 r0.8"][i], r=0.01) for i in range(4)], *[b(0.262, 0.03, 0.202, -0.42 + i * 0.3, 2.075, -0.15, ["#22305a r0.8", "#b9a26f r0.8", "#6c3030 r0.8", "#cbbd9c r0.8"][i]) for i in range(4)]], script=S + "coats")
PROPS["jazz_front_crossword"] = prop([b(0.3, 0.003, 0.36, 0, 0, 0, "#d9cfb6 r0.95")], script=S + "crossword")
PROPS["jazz_front_radio"] = prop([], script=S + "radio")
PROPS["jazz_front_crest"] = prop([], script=S + "crest")


def mirror():
    w, h, y, parts = 1.06, 1.26, 0.99, []
    parts += [b(w, h, 0.02, 0, y, 0.022, "#9fb0bd r0.05 m1"), b(w + 0.1, h + 0.1, 0.02, 0, y - 0.05, 0.01, BLACK)]
    for k, t in ((0.0, COPPER_PAINT), (0.05, BLACK), (0.09, COPPER_PAINT)):
        parts += [b(0.03, h + 2 * k, 0.03, sx * (w / 2 + k), y - k, 0.03, t, r=0.004) for sx in (-1, 1)] + [b(w + 2 * k + 0.03, 0.03, 0.03, 0, yy, 0.03, t, r=0.004) for yy in (y - k - 0.015, y + h + k - 0.015)]
    parts += [b(0.42 - i * 0.12, 0.05, 0.035, 0, y + h + 0.1 + i * 0.05, 0.03, [COPPER_PAINT, BLACK, COPPER_PAINT][i]) for i in range(3)]
    parts += [s(1.5, 0.035, 0.26, 0, 0.8, 0.15, LACQUER), b(1.44, 0.05, 0.2, 0, 0.75, 0.13, COPPER_PAINT), *[tube([[x, 0.76, 0.24], [x, 0.5, 0.18], [x, 0.36, 0.05]], 0.014, COPPER_PAINT) for x in (-0.6, 0.6)]]
    parts += [lathe([[0, 0], [0.055, 0], [0.07, 0.02], [0.06, 0.016], [0, 0.008]], 0.55, 0.835, 0.15, "#2c3a66 r0.15"), *[b(0.05, 0.008, 0.038, 0.5 + i * 0.03, 0.846 + i * 0.008, 0.14 + 0.02 * (i % 2), NAVY, turn=[0, i * 40, 0]) for i in range(3)],
              b(0.2, 0.01, 0.035, -0.5, 0.835, 0.17, DARK, r=0.004), *[b(0.0022, 0.012, 0.03, -0.585 + i * 0.0085, 0.845, 0.17, BLACK) for i in range(20)]]
    return prop(parts, script=S + "hat_mirror")


PROPS["jazz_front_mirror"] = mirror()
PROPS["jazz_front_bench"] = prop([s(1.5, 0.1, 0.5, 0, 0.08, 0, LACQUER, r=0.01), b(1.52, 0.02, 0.52, 0, 0.16, 0, COPPER_PAINT), s(1.5, 0.2, 0.52, 0, 0.18, 0, VELVET, r=0.03), s(1.5, 0.09, 0.54, 0, 0.36, 0, VELVET, r=0.035), *[b(0.012, 0.012, 0.52, x, 0.452, 0, "#121a36 r0.9") for x in (-0.25, 0.25)],
    *[lathe([[0, 0], [0.12, 0], [0.12, 0.44], [0.1, 0.47], [0, 0.475]], sx * 0.85, 0, 0, LACQUER, solid=True, sides=20) for sx in (-1, 1)], *[lathe([[0.121, 0], [0.126, 0], [0.126, 0.012], [0.121, 0.012]], sx * 0.85, y, 0, COPPER_PAINT, sides=20) for sx in (-1, 1) for y in (0.1, 0.36, 0.4)]],
    seats=[{"at": [x, 0.45, 0.02], "size": [0.48, 0.8, 0.55]} for x in (-0.5, 0, 0.5)])
POST = [[0, 0], [0.15, 0], [0.15, 0.012], [0.1, 0.03], [0.04, 0.045], [0.024, 0.06], [0.02, 0.88], [0.03, 0.89], [0.03, 0.915], [0.018, 0.925], [0.034, 0.95], [0.036, 0.97], [0.022, 0.995], [0, 1.0]]
PROPS["jazz_front_rope"] = prop([q for x in (-0.55, 0.55) for q in (lathe(POST, x, 0, 0, BRASS_PAINT, sides=20), hit(0.06, 0.98, 0.06, x, 0, 0))], script=S + "rope")


def gum():
    parts = [s(0.74, 0.56, 0.24, 0, 0.06, 0, "#0d1328 r0.22", r=0.01), s(0.68, 0.07, 0.2, 0, 0, 0, BLACK), s(0.74, 0.86, 0.12, 0, 0.62, -0.06, "#0d1328 r0.22"), b(0.74, 0.16, 0.24, 0, 0.8, 0, "#8c2f2a r0.25", r=0.008), b(0.74, 0.1, 0.24, 0, 0.97, 0, "#0d1328 r0.22"), b(0.74, 0.1, 0.24, 0, 1.46, 0, "#0d1328 r0.22", r=0.008)]
    parts += [b(0.05, 0.42, 0.24, sx * 0.345, 1.06, 0, "#0d1328 r0.22") for sx in (-1, 1)] + [b(0.01, 0.4, 0.02, -0.3 + i * 0.12, 1.07, 0.112, COPPER_PAINT) for i in range(6)] + [b(0.6, 0.4, 0.003, 0, 1.07, 0.105, "glass")]
    parts += [b(0.64 - i * 0.14, 0.05, 0.2 - i * 0.03, 0, 1.56 + i * 0.05, 0, [COPPER_PAINT, "#8c2f2a r0.25", COPPER_PAINT][i], r=0.004) for i in range(3)]
    parts += [b(0.56, 0.012, 0.14, 0, 0.63, 0.13, COPPER_PAINT), b(0.56, 0.04, 0.01, 0, 0.635, 0.2, COPPER_PAINT), *[b(0.01, 0.04, 0.14, sx * 0.28, 0.635, 0.13, COPPER_PAINT) for sx in (-1, 1)]]
    parts += [b(0.012, 0.5, 0.006, -0.3 + i * 0.1, 0.09, 0.122, COPPER_PAINT) for i in range(7)]
    return prop(parts, script=S + "gum_machine")


PROPS["jazz_front_gum"] = gum()
PROPS["jazz_front_easel"] = prop([hit(0.5, 1.3, 0.3, 0, 0, -0.1), *[tube([[sx * 0.36, 0, 0.12], [sx * 0.05, 1.86, -0.14]], 0.014, BRASS_PAINT) for sx in (-1, 1)], tube([[0, 0, -0.5], [0, 1.8, -0.16]], 0.014, BRASS_PAINT), tube([[-0.42, 0.78, 0.035], [0.42, 0.78, 0.035]], 0.012, BRASS_PAINT), *[tube([[x, 0.78, 0.035], [x, 0.78, 0.075], [x, 0.81, 0.08]], 0.008, BRASS_PAINT) for x in (-0.3, 0.3)], sph(0.05, 0.05, 0.05, 0, 1.85, -0.15, BRASS_PAINT, 12)])
PROPS["jazz_front_raid"] = prop([], script=S + "raid")
SCONCE = [b(0.09, 0.3, 0.016, 0, -0.17, 0.008, COPPER_PAINT, r=0.004), b(0.05, 0.36, 0.022, 0, -0.2, 0.011, BLACK, r=0.004), tube([[0, -0.1, 0.02], [0, -0.12, 0.1], [0, -0.04, 0.12]], 0.009, COPPER_PAINT), lathe([[0, 0], [0.03, 0], [0.034, 0.012], [0.012, 0.02], [0, 0.02]], 0, -0.045, 0.12, COPPER_PAINT, sides=14),
          lathe([[0.075, 0], [0.098, 0.0], [0.06, 0.13], [0.05, 0.13], [0.075, 0.0]], 0, 0.0, 0.12, SHADE, sides=20)]
PROPS["jazz_front_sconce"] = prop(SCONCE)
YARNS = ["#c96a52 r1", "#3b4d86 r1", "#ded0ae r1", "#6f8a6a r1", "#8c5a78 r1"]
PROPS["jazz_front_knitting"] = prop([lathe([[0, 0], [0.12, 0], [0.16, 0.1], [0.165, 0.12], [0.15, 0.12], [0.11, 0.02], [0, 0.02]], 0, 0, 0, "#a98452 r0.95", sides=18), *[sph(0.1, 0.095, 0.1, math.cos(i * 1.3) * 0.07, 0.07 + 0.03 * (i % 2), math.sin(i * 1.3) * 0.07, YARNS[i], 12) for i in range(5)],
    *[tube([[sx * 0.02, 0.1, 0], [sx * 0.12, 0.34, 0.04]], 0.0035, NICKEL, sides=6) for sx in (-1, 1)], b(0.2, 0.012, 0.16, 0.14, 0.0, 0.15, "jazz_front_calico", r=0.005)], script=S + "raid")
PROPS["jazz_front_tea"] = prop([lathe([[0, 0], [0.13, 0], [0.14, 0.012], [0, 0.012]], 0, 0, 0, NICKEL), lathe([[0, 0], [0.045, 0], [0.075, 0.03], [0.08, 0.07], [0.055, 0.11], [0.02, 0.12], [0.012, 0.135], [0, 0.14]], 0, 0.012, 0, "#e6dabd r0.2", sides=18), tube([[0.07, 0.06, 0], [0.11, 0.09, 0], [0.125, 0.12, 0]], 0.01, "#e6dabd r0.2"), tube([[-0.07, 0.1, 0], [-0.115, 0.1, 0], [-0.115, 0.05, 0], [-0.075, 0.04, 0]], 0.007, "#e6dabd r0.2"),
    *[q for x in (-0.26, 0.26) for q in (lathe([[0, 0], [0.05, 0.002], [0.062, 0.01], [0, 0.006]], x, 0, 0.02, "#e6dabd r0.2"), lathe([[0, 0], [0.02, 0], [0.036, 0.045], [0.033, 0.045], [0.018, 0.006], [0, 0.006]], x, 0.006, 0.02, "#e6dabd r0.2", sides=16))]], script=S + "raid")
PROPS["jazz_front_banner"] = prop([b(2.5, 0.26, 0.006, 0, -0.13, 0.0, "#e6dabd r0.95"), b(2.5, 0.02, 0.008, 0, -0.12, 0, "#a8483a r0.9"), b(2.5, 0.02, 0.008, 0, 0.1, 0, "#a8483a r0.9"), *[tube([[sx * 1.25, 0.1, 0], [sx * 1.6, 0.3, -0.02]], 0.003, "#e2d6b4 r0.9", sides=5) for sx in (-1, 1)]], script=S + "raid")
PROPS["jazz_front_quilt_pole"] = prop([cyl(0.03, 2.1, 0, -0.42, 0.015, DARK, turn=[0, 0, 90])], script=S + "raid")
PROPS["jazz_front_fern"] = prop([lathe([[0, 0], [0.13, 0], [0.13, 0.03], [0.17, 0.05], [0.2, 0.34], [0.21, 0.36], [0.18, 0.36], [0, 0.3]], 0, 0, 0, COPPER_PAINT, sides=24), hit(0.34, 0.5, 0.34, 0, 0, 0)], models=[{"scene": "res://art/models/calathea_orbifolia_01/calathea_orbifolia_01.gltf", "at": [1, 0.3, 0], "only": ["calathea_orbifolia_01_a"]}])


# --- The stock room

def stock_shelves():
    w, d, parts = 2.7, 0.42, []
    parts += [s(0.05, 2.3, 0.05, x, 0, z, "#6f5a42 r0.9") for x in (-w / 2, -0.45, 0.45, w / 2) for z in (0.03, d - 0.03)]
    ys = [0.12, 0.72, 1.28, 1.82, 2.3]
    parts += [s(w + 0.05, 0.028, d, 0, y, d / 2, "#80684c r0.9") for y in ys] + [hit(w, 2.2, d - 0.06, 0, 0.1, d / 2)]
    r = random.Random(9)
    for k, y in enumerate(ys[:4]):
        x = -w / 2 + 0.08
        while x < w / 2 - 0.2:
            kind = r.choice(["box", "box", "bolt", "tin", "box", "jars"])
            if kind == "box":
                bw, bh = r.uniform(0.2, 0.34), r.uniform(0.14, 0.34)
                if x + bw > w / 2 - 0.05:
                    break
                parts += [b(bw, bh, 0.3, x + bw / 2, y + 0.028, 0.2, r.choice(["#a9804f r0.9", "#2b3a63 r0.85", "#bfa678 r0.9", "#7c4a3c r0.9"]), r=0.004), b(bw * 0.5, 0.05, 0.001, x + bw / 2, y + 0.028 + bh * 0.45, 0.3505, PAPER)]
                x += bw + 0.03
            elif kind == "bolt":
                for i in range(3):
                    parts.append(prism(flat_bolt(0.2, 0.085), 0.36, x + 0.11, y + 0.028 + i * 0.087, 0.2, r.choice(CLOTHS)))
                x += 0.25
            elif kind == "tin":
                parts += [cyl(0.12, 0.17, x + 0.07, y + 0.028, 0.2, r.choice(["#8c2f2a r0.4 m0.3", "#40523f r0.4 m0.3"])), cyl(0.124, 0.012, x + 0.07, y + 0.198, 0.2, NICKEL)]
                x += 0.16
            else:
                for i in range(2):
                    parts += [cyl(0.09, 0.13, x + 0.05 + i * 0.1, y + 0.028, 0.22, ["#d9694f r0.3", "#e6dabd r0.3", "#3b4d86 r0.3"][(k + i) % 3]), cyl(0.08, 0.02, x + 0.05 + i * 0.1, y + 0.158, 0.22, NICKEL)]
                x += 0.23
    top = 2.328 # What the ladder shows.
    parts += [b(0.34, 0.14, 0.008, 0.02, top, 0.24, NAVY), b(0.31, 0.11, 0.002, 0.02, top + 0.016, 0.245, PAPER)]
    parts += [lathe([[0, 0], [0.09, 0], [0.05, 0.08], [0.03, 0.2], [0.035, 0.42], [0, 0.44]], 0.62, top - 0.16, 0.22, "jazz_front_calico", sides=16, turn=[0, 0, 90]), tube([[0.6, top + 0.12, 0.22], [0.66, top + 0.1, 0.28], [0.7, top + 0.06, 0.2]], 0.004, "#e2d6b4 r0.9", sides=5)]
    parts += [b(2.6, 0.002, 0.36, 0, top, 0.21, DUST), b(0.24, 0.0025, 0.24, 0.32, top, 0.2, "#80684c r0.9"), b(0.3, 0.2, 0.3, -0.75, top + 0.002, 0.2, "#7c4a3c r0.9", r=0.005), b(0.3, 0.2, 0.3, -1.12, top + 0.002, 0.2, "#a9804f r0.9", r=0.005)]
    return prop(parts)


PROPS["jazz_front_stock_shelves"] = stock_shelves()
PROPS["jazz_front_crate"] = prop([hit(0.6, 0.38, 0.4, 0, 0, 0)], script=S + "crate")
PROPS["jazz_front_ladder"] = prop([hit(0.44, 1.1, 0.3, 0, 0, -0.1), *[tube([[sx * 0.24, 0, 0.32], [sx * 0.17, 1.42, -0.02]], 0.018, "#b08a58 r0.8") for sx in (-1, 1)], *[tube([[sx * 0.22, 0, -0.38], [sx * 0.16, 1.4, -0.06]], 0.014, "#b08a58 r0.8") for sx in (-1, 1)],
    *[b(0.44 - i * 0.03, 0.022, 0.11, 0, 0.27 + i * 0.28, 0.255 - i * 0.068, "#b08a58 r0.8") for i in range(4)], b(0.36, 0.024, 0.2, 0, 1.4, -0.03, "#9a7548 r0.8"), b(0.3, 0.02, 0.015, 0, 0.5, -0.27, "#b08a58 r0.8"), *[b(0.05, 0.003, 0.05, dice.uniform(-0.12, 0.12), 0.293 + i * 0.28, 0.255 - i * 0.068, ["#3b4d86 r0.6", "#e6dabd r0.6"][i % 2], turn=[0, 30, 0]) for i in range(3)]], script=S + "ladder")
PROPS["jazz_front_broom"] = prop([b(0.09, 0.03, 0.02, 0, 1.4, 0.01, IRON)], script=S + "broom")
PROPS["jazz_front_bulb"] = prop([], script=S + "bulb")
PROPS["jazz_front_sink"] = prop([b(0.62, 0.022, 0.03, 0, 0.86, 0.245, "#e4ded0 r0.15"), b(0.62, 0.022, 0.05, 0, 0.86, -0.225, "#e4ded0 r0.15"), *[b(0.03, 0.022, 0.5, x, 0.86, 0, "#e4ded0 r0.15") for x in (-0.295, 0.295)], *[b(0.03, 0.2, 0.5, x, 0.67, 0, "#e4ded0 r0.15") for x in (-0.295, 0.295)],
    *[b(0.62, 0.2, 0.03, 0, 0.67, z, "#e4ded0 r0.15") for z in (-0.235, 0.245)], b(0.62, 0.03, 0.5, 0, 0.65, 0, "#e4ded0 r0.15"), b(0.62, 0.34, 0.03, 0, 0.88, -0.245, "#e4ded0 r0.15"), cyl(0.05, 0.004, 0, 0.681, 0, NICKEL), tube([[0, 0.65, 0], [0, 0.42, 0], [0, 0.38, -0.05], [0, 0.42, -0.12], [0, 0.45, -0.24]], 0.02, NICKEL),
    *[tube([[x, 0.66, 0.2], [x * 1.05, 0, 0.21]], 0.015, "#e4ded0 r0.3") for x in (-0.27, 0.27)], hit(0.62, 0.86, 0.5, 0, 0, 0), b(0.09, 0.03, 0.06, 0.24, 0.882, -0.225, "#c9b26a r0.6", r=0.01)], script="tap")
PROPS["jazz_front_ledge"] = prop([s(0.5, 0.03, 0.34, 0, 0.98, 0.17, "#80684c r0.9"), *[tube([[x, 0.98, 0.3], [x, 0.7, 0.02]], 0.012, IRON) for x in (-0.2, 0.2)], cyl(0.05, 0.09, 0.19, 1.01, 0.1, "#2b3a63 r0.3"), *[tube([[0.19 + sx * 0.006, 1.03, 0.1], [0.19 + sx * 0.02, 1.17, 0.1 - sx * 0.01]], 0.0035, "#c7a052 r0.5", sides=6) for sx in (-1, 1)]])


def place():
    w = 90 # What stands on a west wall faces east.
    props = [
        P("front_shop_trim", "jazz_front_shop_trim", 0, 3.45), P("front_counter", "jazz_front_counter", 0, 4.22, 180),
        P("front_wall_unit", "jazz_front_wall_unit", 0, 5.5, 180), P("front_drawers", "jazz_front_drawers", 0, 5.5, 180),
        P("front_shelves_north", "jazz_front_shelves_north", -4.9, 2.24, w), P("front_shelves_south", "jazz_front_shelves_south", -4.9, 4.8, w), P("front_cornice", "jazz_front_cornice", -4.9, 3.45, w),
        P("front_secret_door", "jazz_front_secret_door", -5, 3.6, w), P("front_scrape", "jazz_front_scrape", -4.615, 4.12, w),
        P("front_cutting", "jazz_front_cutting", 0, 4.22, 180, 0.94), P("front_wrapping", "jazz_front_wrapping", -1.72, 4.22, 180, 0.94), P("front_bell", "jazz_front_bell", 1.02, 4.08, 180, 0.94),
        P("front_cash_carrier", "jazz_front_cash_carrier", 1.34, 4.2, 180, 0.94, far=[-3.52, 1.55, 0.05]), P("front_scale", "parcel_scale", 1.97, 4.25, 180, 0.94), P("front_spinner", "jazz_front_spinner", 2.38, 4.2, 180, 0.94),
        paper("front_daybook", 1.64, 4.2, 176, 0.942, "jazz_front/daybook"), paper("front_counter_note", -1.05, 4.42, 8, 0.942, "jazz_front/counter_note"),
        P("front_sewing", "jazz_front_sewing", 3.5, 1.72), P("front_sewing_stool", "jazz_front_stool", 3.41, 2.32, 180), P("front_customer_stool", "jazz_front_stool", 2.1, 3.5),
        P("front_dress_form", "jazz_front_dress_form", -3.35, 1.95, toward=-38.0), P("front_pattern_desk", "jazz_front_pattern_desk", -1.95, 1.72), P("front_pattern_book", "jazz_front_pattern_book", -1.95, 1.745, 0, 1.005),
        P("front_remnants", "jazz_front_remnants", 4.66, 4.8, -90), P("front_street_door", "jazz_front_street_door", 3.55, 5.5, 180),
        P("front_clock", "jazz_front_clock", 4.9, 3.6, -90, 2.62), P("front_calendar", "jazz_front_calendar", 2.25, 1.4, 0, 1.62), paper("front_specials", 1.5, 1.42, 0, 1.68, "jazz_front/specials", standing=True, fixed=True),
        P("front_poster_victory", "jazz_front_picture", 3.55, 1.4, 0, 2.05, texture="poster_victory", width=0.62, height=0.98, mat=0.0, caption="Sew for victory. Under it, in pencil: we won. Keep sewing."),
        P("front_poster_sewing", "jazz_front_picture", -1.95, 1.4, 0, 1.98, texture="poster_sewing", width=0.6, height=0.754, mat=0.0, caption="Sewing: a list of jobs. Nobody here has any of them."),
        P("front_plate", "jazz_front_picture", -3.3, 1.4, 0, 2.1, texture="pattern_3", width=0.5, height=0.595, caption="The spring styles for 1928. The stock has not turned over since."),
        P("front_sampler", "jazz_front_picture", 4.9, 2.35, -90, 1.72, texture="sampler", width=0.42, height=0.534, caption="A stitch in time is eight bars’ rest. D.P. counted."),
        *[P(f"front_pendant_{i}", "jazz_front_pendant", x, 2.85, 0, 3.6) for i, x in enumerate((-2.6, 0, 2.6))],
        letters("front_sign_name", 0, 5.5, 180, 3.0, "A. LULL & CO.", 0.3, IVORY, depth=0.03), letters("front_sign_goods", 0, 5.5, 180, 2.72, "DRY GOODS & NOTIONS", 0.12, IVORY, depth=0.02, spacing=0.12),
        letters("front_sign_shelves", -4.628, 3.45, 90, TALL + 0.125, "BY THE YARD", 0.06, BRASS_PAINT, depth=0.004, spacing=0.12),
        # The stock room.
        P("front_stock_shelves", "jazz_front_stock_shelves", 6.5, 1.4), P("front_ladder", "jazz_front_ladder", 6.75, 2.35), P("front_bulb", "jazz_front_bulb", 6.5, 3.5, 0, 3.6),
        letters("front_other_sign", 6.52, 1.646, 0, 2.397, "CLOSED", 0.055, CORAL, depth=0.002),
        P("front_sink", "jazz_front_sink", 5.6, 5.24, 180, spout=[0, 1.06, -0.02], fall=0.36), P("front_broom", "jazz_front_broom", 5.1, 2.35, 90),
        P("front_crate_a", "jazz_front_crate", 6.5, 5.22, 184), P("front_crate_b", "jazz_front_crate", 7.3, 5.24, 176, stencil="THREAD", contents="Thread, white. Lime cordial, by the smell."), P("front_crate_c", "jazz_front_crate", 7.34, 5.25, 186, 0.4, stencil="COTTON", contents="Cotton, sparkling, extra dry."),
        P("front_ledge", "jazz_front_ledge", 7.9, 4.62, -90), paper("front_deliveries", 7.72, 4.55, -90, 1.012, "jazz_front/deliveries"), paper("front_stock_note", 7.885, 2.7, -90, 1.55, "jazz_front/stock_note", standing=True),
        # The foyer.
        P("front_foyer_trim", "jazz_front_foyer_trim", -9.5, 3.45), P("front_runner", "jazz_front_runner", -8.75, 3.6),
        P("front_hat_check", "jazz_front_hat_check", -13.9, 3.18, w), P("front_half_door", "jazz_front_half_door", -12.52, 4.68, -90), P("front_coats", "jazz_front_coats", -13.1, 5.22, 180),
        P("front_dolly_stool", "jazz_front_tall_stool", -13.12, 1.78, 90), P("front_radio", "jazz_front_radio", -12.5, 1.62, -90, 1.06), P("front_crossword", "jazz_front_crossword", -12.52, 2.02, -90, 1.06),
        paper("front_break_sign", -12.45, 2.34, 84, 1.063, "jazz_front/break_sign"), paper("front_dolly_book", -12.55, 4.02, -90, 1.063, "jazz_front/dolly_book"),
        P("front_crest", "jazz_front_crest", -13.9, 3.18, w, 2.84, radius=0.42),
        *[P(f"front_word_{i}", "jazz_front_raid", x, z, yaw, y, while_hiding=hid, text=text, text_height=high, size=[0.4, 0.4, 0.1]) for i, (x, z, yaw, y, hid, text, high) in enumerate([
            (-13.9, 4.32, 90, 2.78, False, "HATS", 0.26), (-13.9, 2.04, 90, 2.78, False, "COATS", 0.26), (-13.9, 4.32, 90, 2.78, True, "YARN", 0.26), (-13.9, 2.04, 90, 2.78, True, "TEA", 0.26),
            (-9.5, 5.5, 180, 2.88, False, "THE LULL", 0.28), (-9.5, 5.5, 180, 2.88, True, "THE SOCIETY", 0.24)])],
        paper("front_house_rules", -12.12, 1.42, 0, 1.62, "jazz_front/house_rules", standing=True, fixed=True),
        P("front_mirror", "jazz_front_mirror", -6.55, 1.42), P("front_bench", "jazz_front_bench", -9.0, 1.72), paper("front_charter", -9.0, 1.425, 0, 1.78, "jazz_front/charter", standing=True, fixed=True),
        P("front_charter_frame", "jazz_front_charter_frame", -9.0, 1.4, 0, 1.78), P("front_foyer_clock", "jazz_front_clock", -11.0, 1.4, 0, 3.0, radius=0.19, case="#0e0d10 r0.2", brand="THE LULL"),
        P("front_rope_west", "jazz_front_rope", -10.85, 4.75, 90), P("front_rope_east", "jazz_front_rope", -8.15, 4.75, 90),
        P("front_gum", "jazz_front_gum", -7.5, 5.34, 180), P("front_easel", "jazz_front_easel", -6.05, 5.08, 192),
        P("front_easel_poster", "jazz_front_raid", -6.05, 5.03, 192, 1.13, while_hiding=False, picture="poster_unusual", size=[0.44, 0.705, 0.1], note="Concerts of unusual music, Wednesdays. Free. Mr. Vane went to all eight."),
        P("front_easel_sew", "jazz_front_raid", -6.05, 5.03, 192, 1.13, picture="poster_victory", size=[0.44, 0.695, 0.1], note="The Society’s position on most things."),
        P("front_photo_street", "jazz_front_picture", -5.1, 2.25, -90, 1.78, texture="photo_street", width=0.98, height=0.722, frame="#0e0d10 r0.2", caption="Fifty-second Street in the rain, by William Gottlieb. The competition."),
        P("front_photo_doorman", "jazz_front_picture", -11.35, 5.5, 180, 1.75, texture="photo_doorman", width=0.62, height=0.775, frame="#0e0d10 r0.2", caption="Gilbert Pinkus, the mayor of 52nd Street, at a door. Photograph by William Gottlieb.", hidden_picture="poster_sewing", hidden_caption="Sewing. A respectable list."),
        P("front_poster_swing", "jazz_front_picture", -7.5, 5.5, 180, 2.35, texture="poster_swing", width=0.95, height=0.547, frame="#0e0d10 r0.2", mat=0.0, caption="Swing Parade, 1937. Positively last week. It has been ten years."),
        P("front_quilt_pole", "jazz_front_quilt_pole", -7.0, 5.4, 180, 3.0), P("front_quilt", "jazz_front_raid", -7.0, 5.42, 180, 2.4, picture="quilt", size=[1.9, 1.19, 0.1], note="The Society’s quilt. Seventy blocks, and one is a map of the exits."),
        P("front_banner", "jazz_front_banner", -13.48, 3.18, w, 2.36, text="THE SOCIETY'S BAZAAR, HATS 25¢", text_height=0.12, material="#18203f r0.6", size=[2.5, 0.26, 0.1]),
        P("front_knitting_a", "jazz_front_knitting", -12.45, 3.9, 60, 1.06), P("front_knitting_b", "jazz_front_knitting", -7.02, 1.6, 0, 0.835), P("front_tea", "jazz_front_tea", -6.35, 1.6, 0, 0.835), paper("front_society_card", -6.6, 1.62, 0, 0.838, "jazz_front/society_card"),
        P("front_umbrellas", "salon_umbrella_stand", -8.1, 1.66), P("front_fern", "jazz_front_fern", -11.75, 5.2),
        *[P(f"front_sconce_{i}", "jazz_front_sconce", x, z, yaw, 1.95) for i, (x, z, yaw) in enumerate([(-5.3, 1.42, 0), (-7.75, 1.42, 0), (-9.85, 1.4, 0), (-10.72, 5.5, 180), (-8.28, 5.5, 180), (-5.1, 4.8, -90)])],
        *[P(f"front_chandelier_{i}", "jazz_front_chandelier", x, 3.45, 0, 3.6) for i, x in enumerate((-7.2, -11.0))],
    ]
    lights = [
        *[glow(f"front_shop_{i}", x, 2.85, 2.8, 1.0, 6, BULB) for i, x in enumerate((-2.6, 0, 2.6))], glow("front_shop_shelves", 0, 4.8, 3.0, 0.45, 4, BULB), glow("front_stock", 6.5, 3.4, 2.5, 0.35, 5, BULB),
        *[glow(f"front_foyer_{i}", x, 3.45, 2.9, 0.75, 6) for i, x in enumerate((-7.2, -11.0))], *[glow(f"front_sconce_{i}", x, z, 2.0, 0.28, 2.4) for i, (x, z) in enumerate([(-5.3, 1.62), (-7.75, 1.62), (-9.85, 1.6), (-10.72, 5.3), (-8.28, 5.3), (-5.3, 4.8)])],
        glow("front_hats", -13.2, 3.1, 2.3, 0.55, 3.5, BULB),
    ]
    return {"props": props, "lights": lights}


PROPS["jazz_front_charter_frame"] = prop([b(0.52, 0.64, 0.012, 0, -0.32, 0.006, IVORY), *[b(0.035, 0.7, 0.035, x, -0.35, 0.017, BLACK, r=0.006) for x in (-0.27, 0.27)], *[b(0.57, 0.035, 0.035, 0, y, 0.017, BLACK, r=0.006) for y in (-0.35, 0.315)], *[b(0.012, 0.6, 0.004, x, -0.3, 0.034, COPPER_PAINT) for x in (-0.25, 0.25)]])

VIEWS = [
    {"name": "shop", "at": [0, 1.67, 1.9], "yaw": 180, "pitch": -4},
    {"name": "shelves", "at": [-1.6, 1.67, 3.1], "yaw": 100, "pitch": -4},
    {"name": "counter", "at": [-0.6, 1.67, 3.1], "yaw": 195, "pitch": -28},
    {"name": "foyer", "at": [-5.6, 1.67, 3.6], "yaw": 90, "pitch": -2},
    {"name": "hats", "at": [-11.2, 1.67, 3.3], "yaw": 92, "pitch": -4},
    {"name": "stock", "at": [5.6, 1.67, 4.0], "yaw": -40, "pitch": -8},
]
