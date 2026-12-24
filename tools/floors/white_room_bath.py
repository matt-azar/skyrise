"""The bathroom and the wardrobe of the white room, and everything in them."""
from floor_kit import *

GOLD, WHITE = "#c2b48e r0.3 m0.6", "#e6e8e0 r0.45"
CHINA, LINEN = "#eef1f2 r0.12", "#eef0ec r0.85"
BLUE, CLOTH = "#d0d6d6 r0.6", "#9fb0b8 r0.85"
GREEN = "#c4ccc0 r0.7"
MARBLE, PALE = "white_room_bath_marble", "white_room_bath_marble_white"
TOP = 3.75
JOINED = 0.02  # How far the lining stands out from the wall.


def lining(rect, openings, sheet, dado, blank={}, frames=True):
    """Panels, moldings and a cornice round a room, counted from its middle.

    `openings` are (wall, middle, width, height) and `blank` the parts of a wall, by
    its letter, that need no frames because something hangs there.
    """
    x0, z0, x1, z1 = rect
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    parts = []

    def put(side, u, w, y, h, d, mat, out=0.0):
        if side in "ns":
            face = z0 - cz + out + d / 2 if side == "n" else z1 - cz - out - d / 2
            parts.append(b(w, h, d, u - cx, y, face, mat))
        else:
            face = x0 - cx + out + d / 2 if side == "w" else x1 - cx - out - d / 2
            parts.append(b(d, h, w, face, y, u - cz, mat))

    def frame(side, a, c, low, high):
        for edge, mat, wide, deep in ((0, WHITE, 0.045, 0.022), (0.05, GOLD, 0.008, 0.012)):
            for y in (low + edge, high - edge - wide):
                put(side, (a + c) / 2, c - a - 2 * edge, y, wide, deep, mat, JOINED)
            for u in (a + edge + wide / 2, c - edge - wide / 2):
                put(side, u, wide, low + edge, high - low - 2 * edge, deep, mat, JOINED)

    for side, lo, hi in (("n", x0, x1), ("s", x0, x1), ("w", z0, z1), ("e", z0, z1)):
        doors = sorted((m, w, h) for s_, m, w, h in openings if s_ == side)
        runs, at = [], lo
        for m, w, h in doors:
            runs.append((at, m - w / 2))
            at = m + w / 2
            put(side, m, w, h, TOP - h, JOINED, sheet)
            for u in (m - w / 2 - 0.055, m + w / 2 + 0.055):
                put(side, u, 0.11, 0, h + 0.11, 0.045, WHITE)
                put(side, u, 0.012, 0.2, h - 0.1, 0.052, GOLD)
            put(side, m, w, h, 0.11, 0.045, WHITE)
            put(side, m, w + 0.3, h + 0.11, 0.05, 0.075, WHITE)
            if frames:
                frame(side, m - w / 2, m + w / 2, h + 0.32, 3.38)
        runs.append((at, hi))
        for a, c in runs:
            wide, u = c - a, (a + c) / 2
            if wide < 0.02:
                continue
            put(side, u, wide, 0, TOP, JOINED, sheet)
            put(side, u, wide, 0, 0.16, 0.04, PALE if dado else WHITE)
            put(side, u, wide, 0.16, 0.02, 0.032, WHITE)
            if dado:
                put(side, u, wide, 0.18, 0.76, 0.03, dado)
                put(side, u, wide, 0.94, 0.05, 0.05, WHITE)
                put(side, u, wide, 0.925, 0.012, 0.045, GOLD)
            inner_a = a + (0.24 if a != lo else 0.16)
            inner_c = c - (0.24 if c != hi else 0.16)
            spans = [(inner_a, inner_c)]
            for ba, bc in blank.get(side, []):
                spans = [q for p, r in spans for q in ((p, min(r, ba)), (max(p, bc), r)) if q[1] - q[0] > 0.3]
            for p, r in spans if frames else []:
                count = max(1, round((r - p) / 1.35))
                step = (r - p + 0.12) / count
                for i in range(count):
                    frame(side, p + i * step, p + (i + 1) * step - 0.12, 1.12 if dado else 0.34, 3.38)
        put(side, (lo + hi) / 2, hi - lo, 3.5, 0.03, 0.05, WHITE)
        put(side, (lo + hi) / 2, hi - lo, 3.53, 0.012, 0.058, GOLD)
        put(side, (lo + hi) / 2, hi - lo, 3.57, 0.08, 0.09, WHITE)
        put(side, (lo + hi) / 2, hi - lo, 3.65, 0.1, 0.15, WHITE)
    return parts


def leg(h, x, z, mat=WHITE, r=0.03):
    """A tapering leg with a gold shoe and collar."""
    return [lathe([[r * 0.45, 0], [r * 0.62, 0.03], [r * 0.5, 0.05], [r * 0.95, h - 0.06], [r * 1.15, h - 0.05], [r * 1.15, h]], x, 0, z, mat, sides=16),
            cyl(r * 1.35, 0.03, x, 0.0, z, GOLD), cyl(r * 2.2, 0.012, x, h - 0.07, z, GOLD)]


def peg(x, y, z):
    return [sph(0.05, 0.05, 0.02, x, y - 0.025, z + 0.01, GOLD, sides=14), tube([[0, 0, 0], [0, 0, 0.09], [0, 0.03, 0.11]], 0.008, GOLD, x, y, z), sph(0.022, 0.022, 0.022, x, y + 0.02, z + 0.11, GOLD, sides=10)]


def false_door():
    leaf = "#dfe4dc r0.45"
    return [b(0.95, 2.1, 0.012, 0, 0, 0.026, leaf), hit(0.95, 2.1, 0.03, 0, 0, 0.015)]


def basin(x, z):
    outline = [[0.05, 0], [0.13, 0.004], [0.205, 0.05], [0.222, 0.075], [0.215, 0.085], [0.2, 0.078], [0.15, 0.04], [0.06, 0.028], [0, 0.026]]
    bowl = lathe(outline, x, 0.9, z, CHINA, sides=40)
    return [bowl, cyl(0.035, 0.006, x, 0.926, z, GOLD)]


def spout(x):
    return [lathe([[0.028, 0], [0.024, 0.012], [0.014, 0.03], [0.013, 0.1]], x, 0.9, 0.1, GOLD, sides=18),
            tube([[0, 0, 0], [0, 0.07, 0.01], [0, 0.11, 0.05], [0, 0.11, 0.1], [0, 0.085, 0.137]], 0.011, GOLD, x, 1.0, 0.1, sides=12)] + [
            lathe([[0.024, 0], [0.018, 0.014], [0.01, 0.024], [0.01, 0.056]], x + dx, 0.9, 0.1, GOLD, sides=16) for dx in (-0.16, 0.16)]


BATH, CLOSET = [8.1, -4.9, 17.1, 3.1], [1.8, 1.4, 7.9, 3.1]
KINDS = {
    "wr_bath_lining": prop(lining(BATH, [("n", 9.4, .95, 2.1), ("n", 15.8, .95, 2.1), ("s", 13.3, .95, 2.1), ("s", 11.9, .95, 2.1), ("w", 2.25, .95, 2.1)], BLUE, MARBLE, {"n": [(10.6, 14.6)], "e": [(1.7, 2.8)]})
                           + [q for z in (0.6, 1.3) for q in [tube([[0, 0, 0], [0.09, 0, 0], [0.11, 0.03, 0]], 0.008, GOLD, -4.48, 1.76, z + 0.9), sph(0.02, 0.05, 0.05, -4.47, 1.735, z + 0.9, GOLD, sides=14), sph(0.022, 0.022, 0.022, -4.37, 1.78, z + 0.9, GOLD, sides=10)]]
                           + [tube([[0, 0, 0], [0, 0, -0.09], [0, 0.03, -0.11]], 0.008, GOLD, 0, 1.74, 3.98), sph(0.05, 0.05, 0.02, 0, 1.715, 3.97, GOLD, sides=14)], merge=True),
    "wr_bath_closet_lining": prop(lining(CLOSET, [("s", 4.6, .95, 2.1), ("e", 2.25, .95, 2.1)], GREEN, None, {"n": [(1.8, 6.5)], "w": [(1.8, 2.7)], "s": [(2.2, 3.6)]}), merge=True),
    "wr_bath_false_door": prop(false_door(), script="white_room/bath_oddity", merge=True),
    "wr_bath_tub": prop([
        s(1.56, 0.07, 2.6, 0, 0, 0, MARBLE), hit(1.32, 0.62, 2.32, 0, 0, 0),
        b(1.28, 0.48, 0.03, 0, 0.07, 1.125, PALE), b(1.28, 0.48, 0.03, 0, 0.07, -1.125, PALE),
        b(0.03, 0.48, 2.28, 0.625, 0.07, 0, PALE), b(0.03, 0.48, 2.28, -0.625, 0.07, 0, PALE),
        *[b(1.33, 0.06, 0.03, 0, 0.07, z, PALE) for z in (-1.145, 1.145)], *[b(0.03, 0.06, 2.32, x, 0.07, 0, PALE) for x in (-0.65, 0.65)],
        *[b(1.38, 0.05, 0.05, 0, 0.57, z, PALE) for z in (-1.157, 1.157)], *[b(0.05, 0.05, 2.36, x, 0.57, 0, PALE) for x in (-0.655, 0.655)],
        *[b(1.36, 0.02, 0.03, 0, 0.55, z, GOLD) for z in (-1.15, 1.15)], *[b(0.03, 0.02, 2.34, x, 0.55, 0, GOLD) for x in (-0.655, 0.655)],
        # A sunk panel on each side, ringed in gold.
        *[b(1.0, 0.008, 0.006, 0, y, z, GOLD) for y in (0.19, 0.48) for z in (-1.142, 1.142)], *[b(0.008, 0.298, 0.006, x, 0.19, z, GOLD) for x in (-0.5, 0.5) for z in (-1.142, 1.142)],
        *[b(0.006, 0.008, 2.0, x, y, 0, GOLD) for y in (0.19, 0.48) for x in (-0.642, 0.642)], *[b(0.006, 0.298, 0.008, x, 0.19, z, GOLD) for x in (-0.642, 0.642) for z in (-1.0, 1.0)],
        *[lathe([[0.03, 0], [0.026, 0.01], [0.012, 0.02], [0.012, 0.075]], 0.56, 0.62, z, GOLD, sides=16) for z in (-0.2, 0.2)],
        lathe([[0.04, 0], [0.034, 0.012], [0.019, 0.03], [0.018, 0.12]], 0.56, 0.62, 0, GOLD, sides=20),
        tube([[0, 0, 0], [0, 0.09, 0], [-0.05, 0.15, 0], [-0.13, 0.17, 0], [-0.21, 0.15, 0], [-0.26, 0.095, 0]], 0.017, GOLD, 0.56, 0.73, 0, sides=14),
    ], script="white_room/bath_tub", merge=True, seats=[{"at": [0, 0.16, -0.44], "yaw": 0, "size": [1.42, 0.64, 2.44]}]),
    "wr_bath_vanity": prop([
        s(2.6, 0.05, 0.58, 0, 0.85, 0.29, PALE, r=0.012), b(2.5, 0.12, 0.5, 0, 0.73, 0.27, WHITE), hit(2.5, 0.85, 0.5, 0, 0, 0.27),
        b(2.52, 0.012, 0.52, 0, 0.838, 0.27, GOLD), *[b(0.72, 0.008, 0.006, x, y, 0.522, GOLD) for x in (-0.8, 0, 0.8) for y in (0.75, 0.81)],
        *[b(0.008, 0.068, 0.006, x + dx, 0.75, 0.522, GOLD) for x in (-0.8, 0, 0.8) for dx in (-0.356, 0.356)],
        *[q for x in (-1.2, -0.4, 0.4, 1.2) for q in leg(0.73, x, 0.47, r=0.034)], *[q for x in (-1.2, 1.2) for q in leg(0.73, x, 0.07, r=0.034)],
        b(2.36, 0.025, 0.36, 0, 0.2, 0.27, PALE, r=0.008), b(2.6, 0.1, 0.02, 0, 0.9, 0.01, PALE),
        *basin(-0.66, 0.33), *basin(0.66, 0.33), *spout(-0.66), *spout(0.66),
        *[lathe([[0.05, 0], [0.09, 0.05], [0.1, 0.14], [0.06, 0.22], [0.045, 0.26], [0.055, 0.28], [0, 0.27]], x, 0.225, 0.27, CHINA) for x in (-0.8, 0.8)],
        *[q for x in (-0.4, 0, 0.4) for q in [cyl(0.075, 0.3, x, 0.262, 0.27, LINEN, turn=[90, 0, 0])]],
    ], script="white_room/bath_vanity", merge=True),
    "wr_bath_mirror": prop([
        *[b(2.74, 0.1, 0.05, 0, y, 0, WHITE, r=0.015) for y in (-0.76, 0.66)], *[b(0.1, 1.42, 0.05, x, -0.71, 0, WHITE, r=0.015) for x in (-1.3, 1.3)],
        *[b(2.56, 0.014, 0.03, 0, y, 0.014, GOLD) for y in (-0.68, 0.666)], *[b(0.014, 1.35, 0.03, x, -0.675, 0.014, GOLD) for x in (-1.257, 1.257)],
        prism([[-0.55, 0], [-0.5, 0.05], [-0.34, 0.06], [-0.2, 0.13], [0, 0.19], [0.2, 0.13], [0.34, 0.06], [0.5, 0.05], [0.55, 0]], 0.04, 0, 0.75, 0, WHITE),
        sph(0.24, 0.11, 0.05, 0, 0.78, 0.02, GOLD), sph(0.17, 0.07, 0.06, 0, 0.8, 0.02, WHITE),
        *[sph(0.09, 0.09, 0.05, x, -0.755 + dy, 0.012, GOLD, sides=14) for x in (-1.3, 1.3) for dy in (0, 1.42)],
    ], script="white_room/bath_mirror", merge=True),
    "wr_bath_sconce": prop([
        sph(0.09, 0.2, 0.03, 0, -0.1, 0.01, GOLD, sides=16), tube([[0, 0, 0], [0, -0.05, 0.07], [0, -0.02, 0.13], [0, 0.05, 0.14]], 0.008, GOLD, 0, 0, 0.01),
        lathe([[0.03, 0], [0.036, 0.008], [0.02, 0.016]], 0, 0.05, 0.15, GOLD, sides=16), sph(0.13, 0.15, 0.13, 0, 0.06, 0.15, "#f2f7fa r0.4 g0.7"),
    ], merge=True),
    "wr_bath_toilet": prop([
        lathe([[0.13, 0], [0.135, 0.02], [0.1, 0.08], [0.095, 0.2], [0.15, 0.3], [0.19, 0.38], [0.195, 0.42], [0.15, 0.42], [0.13, 0.36], [0.11, 0.26], [0, 0.22]], 0, 0, 0.05, CHINA, sides=36),
        hit(0.38, 0.42, 0.46, 0, 0, 0.06), s(0.42, 0.44, 0.17, 0, 0.42, -0.18, CHINA, r=0.03), b(0.2, 0.42, 0.16, 0, 0, -0.18, CHINA, r=0.03),
        b(0.46, 0.035, 0.2, 0, 0.855, -0.18, CHINA, r=0.012), b(0.43, 0.008, 0.18, 0, 0.848, -0.18, GOLD), sph(0.05, 0.03, 0.05, 0, 0.88, -0.18, GOLD),
        lathe([[0.15, 0], [0.198, 0.003], [0.2, 0.014], [0.15, 0.018]], 0, 0.42, 0.05, WHITE, sides=36),
        *[cyl(0.02, 0.03, x, 0.42, -0.1, GOLD) for x in (-0.07, 0.07)],
    ], script="white_room/bath_toilet", merge=True, seats=[{"at": [0, 0.47, 0.02], "yaw": 0, "size": [0.46, 0.62, 0.6]}]),
    "wr_bath_towel_rail": prop([q for x in (-0.38, 0.38) for q in [sph(0.06, 0.06, 0.02, x, 1.25, 0.01, GOLD, sides=16), tube([[0, 0, 0], [0, 0, 0.09]], 0.009, GOLD, x, 1.28, 0)]] + [tube([[-0.4, 0, 0], [0.4, 0, 0]], 0.011, GOLD, 0, 1.28, 0.09, sides=12)],
                               script="white_room/bath_oddity", merge=True),
    "wr_bath_towels": prop([s(0.44, 0.03, 0.36, 0, 0.59, 0, PALE, r=0.01), b(0.4, 0.05, 0.32, 0, 0.54, 0, WHITE), hit(0.4, 0.5, 0.32, 0, 0, 0), *[q for x in (-0.17, 0.17) for z in (-0.13, 0.13) for q in leg(0.54, x, z, r=0.02)], b(0.34, 0.015, 0.26, 0, 0.18, 0, WHITE)],
                           script="white_room/bath_oddity", merge=True),
    "wr_bath_bench": prop([s(1.2, 0.08, 0.42, 0, 0.32, 0, WHITE, r=0.012), b(1.21, 0.01, 0.43, 0, 0.335, 0, GOLD), b(1.16, 0.1, 0.4, 0, 0.39, 0, CLOTH, r=0.045), hit(1.16, 0.46, 0.4, 0, 0, 0),
                           *[q for x in (-0.54, 0.54) for z in (-0.16, 0.16) for q in leg(0.32, x, z)], *[sph(0.02, 0.012, 0.02, x, 0.486, z, GOLD, sides=8) for x in (-0.4, -0.2, 0, 0.2, 0.4) for z in (-0.08, 0.08)]],
                          seats=[{"at": [x, 0.49, 0], "yaw": 0, "size": [0.58, 0.95, 0.5]} for x in (-0.3, 0.3)], merge=True),
    "wr_bath_scale": prop([s(0.34, 0.035, 0.34, 0, 0.012, 0, PALE, r=0.012), b(0.3, 0.008, 0.3, 0, 0.045, 0, "#aebcc3 r0.7", r=0.003), lathe([[0.09, 0], [0.088, 0.008], [0.078, 0.009], [0.078, 0.005], [0, 0.005]], 0, 0.053, 0, GOLD, sides=36),
                           cyl(0.154, 0.004, 0, 0.0585, 0, "#f4f4ee r0.6"), *[cyl(0.03, 0.014, x, 0, z, GOLD) for x in (-0.13, 0.13) for z in (-0.13, 0.13)]], script="white_room/bath_scale", merge=True),
    "wr_bath_cabinet": prop([
        s(0.9, 0.2, 0.33, 0, 0, 0.165, WHITE), s(0.9, 0.06, 0.34, 0, 2.0, 0.17, WHITE), b(0.98, 0.05, 0.38, 0, 2.06, 0.19, WHITE, r=0.012), b(0.94, 0.012, 0.36, 0, 2.05, 0.18, GOLD),
        s(0.02, 1.8, 0.31, -0.44, 0.2, 0.155, WHITE), s(0.02, 1.8, 0.31, 0.44, 0.2, 0.155, WHITE), s(0.86, 1.8, 0.02, 0, 0.2, 0.01, CLOTH),
        *[s(0.86, 0.02, 0.26, 0, y, 0.15, WHITE) for y in (0.46, 0.73, 1.0, 1.3, 1.62)], b(0.86, 0.01, 0.01, 0, 0.19, 0.333, GOLD),
        *[b(0.3, 0.05, 0.2, 0.2, 0.48 + i * 0.052, 0.15, LINEN, r=0.02) for i in range(3)], *[b(0.3, 0.05, 0.2, -0.2, 0.48 + i * 0.052, 0.15, CLOTH, r=0.02) for i in range(3)],
        *[cyl(0.1, 0.1, x, 1.64 + y, 0.14, LINEN) for x, y in ((-0.25, 0), (-0.13, 0), (-0.19, 0.1), (0.2, 0), (0.32, 0))], *[cyl(0.035, 0.102, x, 1.64 + y, 0.14, "#b9a98c r0.9") for x, y in ((-0.25, 0), (-0.13, 0), (-0.19, 0.1), (0.2, 0), (0.32, 0))],
    ], script="white_room/bath_cabinet", merge=True),
    "wr_bath_robes": prop([], script="white_room/bath_robes"),
    "wr_bath_urn": prop([s(0.42, 0.1, 0.42, 0, 0, 0, PALE), s(0.32, 0.8, 0.32, 0, 0.1, 0, MARBLE), b(0.4, 0.05, 0.4, 0, 0.9, 0, PALE, r=0.012), b(0.35, 0.012, 0.35, 0, 0.888, 0, GOLD),
                         lathe([[0.08, 0], [0.085, 0.02], [0.035, 0.06], [0.04, 0.09], [0.12, 0.17], [0.155, 0.28], [0.15, 0.36], [0.1, 0.43], [0.085, 0.47], [0.11, 0.5], [0.1, 0.51], [0.0, 0.46]], 0, 0.95, 0, CHINA, sides=36),
                         *[tube([[0, 0, 0], [0.06, 0.05, 0], [0.05, 0.13, 0], [-0.02, 0.15, 0]], 0.009, GOLD, 0.145, 1.24, 0), tube([[0, 0, 0], [-0.06, 0.05, 0], [-0.05, 0.13, 0], [0.02, 0.15, 0]], 0.009, GOLD, -0.145, 1.24, 0)]], merge=True),
    # The wardrobe.
    "wr_bath_gowns": prop([
        tube([[-1.3, 0, 0], [1.3, 0, 0]], 0.014, GOLD, 0, 1.955, 0.27, sides=12), *[tube([[0, 0, 0], [0, 0, 0.27]], 0.01, GOLD, x, 1.955, 0) for x in (-1.28, 0, 1.28)],
        b(2.64, 0.035, 0.42, 0, 2.12, 0.21, WHITE, r=0.01), b(2.64, 0.012, 0.01, 0, 2.13, 0.42, GOLD), hit(2.6, 2.1, 0.17, 0, 0, 0.085), b(2.64, 0.08, 0.4, 0, 0, 0.2, WHITE, r=0.01),
        *[b(0.36, 0.2, 0.3, x, 2.155, 0.2, m, r=0.01) for x, m in ((-1.05, CLOTH), (-0.62, LINEN), (0.95, CLOTH))], *[b(0.37, 0.05, 0.31, x, 2.33, 0.2, GOLD if x > 0 else WHITE, r=0.01) for x in (-1.05, -0.62, 0.95)],
    ], script="white_room/bath_gowns", merge=True),
    "wr_bath_slippers": prop([q for i in range(12) for q in [
        prism([[0.03, 0], [0.04, 0.05], [0.036, 0.1], [0.046, 0.17], [0.04, 0.225], [0.018, 0.25], [-0.012, 0.24], [-0.034, 0.2], [-0.03, 0.12], [-0.034, 0.05], [-0.026, 0.0]], 0.014, (i - 5.5) * 0.2, 0.0, 0.2, "#4a4038 r0.8", turn=[90, 0, 0]),
        sph(0.084, 0.075, 0.13, (i - 5.5) * 0.2 + 0.004, 0.0, 0.29, "#6f8f78 r0.9", sides=16), sph(0.02, 0.02, 0.02, (i - 5.5) * 0.2 + 0.004, 0.066, 0.29, GOLD, sides=8)]], script="white_room/bath_oddity", merge=True),
    "wr_bath_hats": prop([*[b(1.66, 0.03, 0.42, 0, y, 0.21, WHITE, r=0.008) for y in (0.99, 1.52)], *[b(1.66, 0.01, 0.01, 0, y + 0.01, 0.42, GOLD) for y in (0.99, 1.52)], *[b(0.03, 1.62, 0.36, x, 0.1, 0.18, WHITE) for x in (-0.83, 0.83)],
                          hit(1.66, 2.1, 0.17, 0, 0, 0.085), b(1.66, 0.1, 0.38, 0, 0, 0.19, WHITE), b(1.62, 0.03, 0.36, 0, 0.46, 0.18, WHITE)], script="white_room/bath_hats", merge=True),
    "wr_bath_knits": prop([b(w, 0.045, 0.2 + w * 0.2, -0.52 + i * 0.26, 0.002 + j * 0.043, 0, [CLOTH, "#6f8f78 r0.9", "#d8d2c0 r0.95"][(i + j) % 3], r=0.02) for i, w in enumerate((0.12, 0.16, 0.2, 0.225, 0.235)) for j in range(6)], script="white_room/bath_oddity", merge=True),
    "wr_bath_chest": prop([
        b(1.18, 0.05, 0.31, 0, 0.92, 0.0, PALE, r=0.01), b(1.16, 0.012, 0.3, 0, 0.91, 0.0, GOLD), s(0.02, 0.83, 0.29, -0.57, 0.09, 0.0, WHITE), s(0.02, 0.83, 0.29, 0.57, 0.09, 0.0, WHITE),
        s(1.14, 0.83, 0.02, 0, 0.09, -0.14, WHITE), b(1.16, 0.03, 0.29, 0, 0.09, 0.0, WHITE), hit(1.14, 0.1, 0.28, 0, 0, 0), hit(1.14, 0.03, 0.29, 0, 0.92, 0),
        *[b(1.12, 0.022, 0.28, 0, y, 0.0, WHITE) for y in (0.374, 0.644)], *[q for x in (-0.53, 0.53) for z in (-0.11, 0.11) for q in leg(0.09, x, z)],
        # A tray of collar studs.
        lathe([[0.0, 0.0], [0.06, 0.0], [0.075, 0.012], [0.072, 0.012], [0.058, 0.004], [0, 0.004]], -0.36, 0.97, 0, GOLD), *[sph(0.009, 0.009, 0.009, -0.36 + 0.03 * math.cos(i * 1.7), 0.974, 0.03 * math.sin(i * 1.7), CHINA, sides=8) for i in range(9)],
    ], script="white_room/bath_chest", merge=True),
    "wr_bath_shelves": prop([*[b(1.4, 0.03, 0.3, 0, y, 0, WHITE, r=0.006) for y in (0.0, 0.5, 0.94)], *[b(1.4, 0.01, 0.01, 0, y + 0.01, 0.15, GOLD) for y in (0.5, 0.94)], *[b(0.03, 0.94, 0.29, x, 0, 0, WHITE) for x in (-0.7, 0.7)], hit(1.4, 0.97, 0.22, 0, 0, -0.03)], merge=True),
    "wr_bath_shoes": prop([], script="white_room/bath_shoes"),
    "wr_bath_suitcase": prop([b(0.6, 0.4, 0.2, 0, 0.0, 0, "#8a6a48 r0.6", r=0.03), *[b(0.03, 0.402, 0.204, x, -0.001, 0, "#5a4230 r0.6", r=0.02) for x in (-0.18, 0.18)], b(0.605, 0.006, 0.205, 0, 0.2, 0, "#5a4230 r0.6"),
                              *[b(0.05, 0.05, 0.008, x, 0.19, 0.103, GOLD, r=0.003) for x in (-0.18, 0.18)], tube([[-0.07, 0, 0], [-0.06, 0.035, 0], [0.06, 0.035, 0], [0.07, 0, 0]], 0.009, "#5a4230 r0.6", 0, 0.4, 0)], script="white_room/bath_oddity", merge=True),
    "wr_bath_tissue": prop([b(0.42, 0.06, 0.26, 0, 0, 0, "#f4f5f1 r0.9", r=0.015), b(0.36, 0.05, 0.22, 0, 0.05, 0, LINEN, r=0.02, turn=[0, 4, 0]), b(0.1, 0.025, 0.05, 0, 0.095, 0.02, LINEN, r=0.01)], script="white_room/bath_oddity", merge=True),
    "wr_bath_scarf": prop([b(0.34, 0.03, 0.22, 0, 0, 0, "#f6f6f2 r0.35", r=0.014), b(0.33, 0.028, 0.21, 0, 0.026, 0, "#f6f6f2 r0.35", r=0.013), b(0.1, 0.02, 0.24, 0.05, 0.05, 0.02, "#f6f6f2 r0.35", r=0.009), *[cyl(0.004, 0.05, -0.15 + i * 0.012, 0.0, 0.125, "#f6f6f2 r0.35", turn=[60, 0, 0]) for i in range(25)]], script="white_room/bath_oddity", merge=True),
    "wr_bath_shawl": prop([b(0.42, 0.055, 0.27, 0, 0, 0, "#8c9ba2 r1", r=0.026), b(0.4, 0.055, 0.26, 0, 0.045, 0, "#8c9ba2 r1", r=0.026, turn=[0, -3, 0]), b(0.05, 0.004, 0.05, 0.12, 0.099, 0.05, "#6f8f78 r1", turn=[0, 12, 0])], script="white_room/bath_oddity", merge=True),
    "wr_bath_long_mirror": prop([*[b(0.94, 0.07, 0.05, 0, y, 0, WHITE, r=0.015) for y in (-1.02, 0.95)], *[b(0.07, 1.97, 0.05, x, -0.99, 0, WHITE, r=0.015) for x in (-0.435, 0.435)], *[b(0.012, 1.9, 0.03, x, -0.95, 0.014, GOLD) for x in (-0.402, 0.402)], *[b(0.81, 0.012, 0.03, 0, y, 0.014, GOLD) for y in (-0.956, 0.944)],
                                 hit(0.94, 2.0, 0.04, 0, -1.0, 0), sph(0.16, 0.09, 0.05, 0, 0.99, 0.01, GOLD)], script="white_room/bath_glass", merge=True),
}

PROPS = [
    P("bath_lining", "wr_bath_lining", 12.6, -0.9),
    P("bath_vanity", "wr_bath_vanity", 12.6, -4.87),
    P("bath_mirror", "wr_bath_mirror", 12.6, -4.85, y=1.8, wide=2.5, high=1.34, reach=8.5, dots=400),
    P("bath_sconce_west", "wr_bath_sconce", 11.02, -4.88, y=1.75), P("bath_sconce_east", "wr_bath_sconce", 14.18, -4.88, y=1.75),
    P("bath_tub", "wr_bath_tub", 12.6, -0.6, yaw=180),
    P("bath_toilet", "wr_bath_toilet", 16.79, -1.6, yaw=270), P("bath_toilet_twin", "wr_bath_toilet", 8.41, -1.6, yaw=90, solid=True),
    P("bath_card", "document", 17.07, -1.15, yaw=270, y=1.45, text="white_room_bath/chair_of_water", standing=True),
    P("bath_robes", "wr_bath_robes", 8.13, 0.95, yaw=90), P("bath_towel_rail", "wr_bath_towel_rail", 17.07, 1.04, yaw=270, sort="towel_rail"),
    P("bath_towels", "wr_bath_towels", 13.85, -0.35, sort="towels"),
    P("bath_bench_west", "wr_bath_bench", 9.9, 2.8, yaw=180), P("bath_bench_east", "wr_bath_bench", 15.3, 2.8, yaw=180),
    P("bath_scale", "wr_bath_scale", 14.95, -4.2), P("bath_cabinet", "wr_bath_cabinet", 17.06, 2.25, yaw=270),
    P("bath_false_door_south", "wr_bath_false_door", 11.9, 3.1, yaw=180, sort="door_south"), P("bath_false_door_north", "wr_bath_false_door", 15.8, -4.9, sort="door_north"),
    P("bath_urn_west", "wr_bath_urn", 8.5, -4.5), P("bath_urn_east", "wr_bath_urn", 16.7, -4.5),
    P("bath_closet_lining", "wr_bath_closet_lining", 4.85, 2.25),
    P("bath_gowns", "wr_bath_gowns", 3.3, 1.42), P("bath_slippers", "wr_bath_slippers", 3.3, 1.42, y=0.08, sort="slippers"),
    P("bath_hats", "wr_bath_hats", 5.6, 1.42), P("bath_knits", "wr_bath_knits", 5.6, 1.61, y=0.49, sort="knits"),
    P("bath_chest", "wr_bath_chest", 2.95, 2.92, yaw=180),
    P("bath_shelves", "wr_bath_shelves", 6.15, 2.92, yaw=180), P("bath_shoes", "wr_bath_shoes", 6.15, 2.92, y=0.53, yaw=180), P("bath_suitcase", "wr_bath_suitcase", 6.35, 2.92, y=0.03, yaw=180, sort="suitcase"),
    P("bath_tissue", "wr_bath_tissue", 5.85, 2.92, y=0.97, yaw=180, sort="tissue", last=0), P("bath_scarf", "wr_bath_scarf", 6.1, 2.92, y=0.97, yaw=180, sort="scarf", first=1, last=1),
    P("bath_shawl", "wr_bath_shawl", 6.3, 2.92, y=0.97, yaw=180, sort="shawl", first=2),
    P("bath_long_mirror", "wr_bath_long_mirror", 1.85, 2.25, y=1.12, yaw=90, wide=0.8, high=1.9, reach=6.5, dots=460),
]
LIGHTS = [
    # What the ceiling gives back.
    Lt("bath_ceiling", 10.3, -0.9, 3.3, e=0.34, r=8, c="#eef4ff", panel=False, rep=(2, 1, 4.6, 0)),
    Lt("wardrobe_ceiling", 3.3, 2.25, 3.4, e=0.28, r=5, c="#eef4ff", panel=False, rep=(2, 1, 3.1, 0)),
]
T, U = "Generated/Props/BathMirror/Station", {"use": True}
VIEWS = [
    ("bath_basins", [12.6, 1.67, -1.9], 0, -8, {}), ("bath_tub", [14.9, 1.67, 1.3], 50, -20, {}), ("bath_south", [12.6, 1.67, -3.6], 180, -8, {}),
    ("bath_west", [12.0, 1.67, -1.0], 90, -10, {}), ("bath_east", [13.6, 1.67, 0.2], 270, -10, {}),
    ("bath_mirror", [12.6, 1.67, -3.7], 0, 0, {"station": T, "use": True}),
    ("bath_counter", [12.6, 1.55, -4.15], 0, -45, {}), ("bath_toilet", [15.6, 1.5, -1.3], 285, -28, {}), ("bath_scale", [14.95, 0.5, -4.1], 0, -75, {}),
    ("bath_closet", [7.5, 1.67, 2.35], 82, -10, {}), ("bath_closet_east", [2.3, 1.67, 2.3], 275, -10, {}), ("bath_gowns", [3.3, 1.5, 2.75], 0, -8, {}), ("bath_hats", [5.6, 1.5, 2.8], 0, -8, {}),
    ("bath_chest", [2.9, 1.6, 2.0], 180, -45, {}), ("bath_shelves", [6.15, 1.5, 1.7], 180, -35, {}),
]
