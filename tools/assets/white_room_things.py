#!/usr/bin/env python3
"""Shapes what is worn in the white room's wardrobe and bathroom: gowns, slippers, shoes, hats, sweaters and linen.

    python3 tools/assets/white_room_things.py                  all of them
    python3 tools/assets/white_room_things.py white_room_robe  only this one
"""
import sys

ASKED = sys.argv[1:]
sys.argv[1:] = ["nothing"] # Only its shapes are wanted, not its models.
from moby_things import * # noqa: E402

GREEN, BLUE, CREAM, WHITE = "#7f9f88", "#a9bac2", "#dcd6c6", "#f0f1ec"


def want(name):
    if ASKED and name not in ASKED:
        return False
    start(9)
    return True


if want("white_room_robe"):
    # A dressing gown 1.25 long, hanging by its collar at the origin. The game colors its cloth and its trim.
    robe = Garment([[-1.25, 0.245, 0.115], [-0.95, 0.225, 0.107], [-0.62, 0.192, 0.095], [-0.47, 0.176, 0.086], [-0.32, 0.182, 0.088], [-0.18, 0.168, 0.078], [-0.11, 0.135, 0.064], [-0.055, 0.075, 0.05], [-0.015, 0.05, 0.04]],
                   folds=0.02, waves=5, color="#ffffff", dark="#a8a8a8", rough=0.95)
    plain, trim = [robe.body(9)], []
    for s in (1, -1):
        arm = [[0.246, -0.64, 0.045], [0.25, -0.52, 0.036], [0.238, -0.36, 0.02], [0.214, -0.23, 0.006], [0.175, -0.145, 0.0], [0.12, -0.085, 0.0]]
        plain.append(robe.sleeve(s, arm, [0.066, 0.064, 0.062, 0.06, 0.055, 0.04], 0.8))
        trim.append(robe.sleeve(s, [[0.245, -0.655, 0.046], [0.249, -0.575, 0.041]], [0.071, 0.07], 0.8))
        # A shawl collar, from the sash up and round the neck.
        trim.append(robe.strip([[s * 0.03, -0.46], [s * 0.16, -0.36], [s * 0.36, -0.24], [s * 0.6, -0.13], [s * 0.95, -0.065], [s * 1.6, -0.035], [s * 2.5, -0.03], [s * 3.13, -0.03]], [0.012, 0.03, 0.038, 0.038, 0.03, 0.026, 0.026, 0.026], 0.012, 0.007, "#ffffff", 2))
        pocket = [[s * 0.75, -0.76], [s * 0.75, -0.7], [s * 0.75, -0.64]]
        plain.append(robe.strip(pocket, [0.056] * 3, 0.009, 0.006, "#f4f4f4", 2))
        trim.append(robe.strip([[s * 0.75, -0.645], [s * 0.75, -0.615]], [0.057] * 2, 0.012, 0.007, "#ffffff", 2))
        # The ends of the sash.
        end = [[s * 0.02, -0.48], [s * 0.07, -0.56], [s * 0.1, -0.7], [s * 0.12, -0.82 - 0.05 * s]]
        trim.append(robe.strip(end, [0.012, 0.018, 0.019, 0.021], 0.014, 0.007, "#ececec", 1))
    trim.append(tint(loft([[robe.at(-math.tau * k / 28, y, off) for k in range(28)] for y, off in ((-0.5, 0.004), (-0.493, 0.01), (-0.45, 0.01), (-0.443, 0.004))], caps=False), "#ffffff", 0.95))
    x, y, z = robe.at(0.03, -0.473, 0.016)
    trim.append(tint(ball([0.045, 0.045, 0.024], [x, y, z], 9, 6), "#e4e4e4", 0.95))
    plain.append(robe.strip([[0.02, -1.24], [0.02, -0.95], [0.02, -0.7], [0.02, -0.52]], [0.022] * 4, 0.006, 0.005, "#f0f0f0", 1))
    named(plain, "cloth")
    named(trim, "trim")
    save("white_room_robe", "Dressing gown hanging by its collar", shade=0.5)


def slipper(s, color, piping):
    """Felt, open at the heel. Toe to +z."""
    def ring(grow, y, back=-0.128):
        out = []
        for k in range(20):
            a = math.tau * k / 20
            c = math.cos(a)
            out.append([math.sin(a) * (0.041 + 0.0045 * math.sin(c * 2.2) + grow) - 0.006 * s * ease(0, 1, c), y, c * (0.128 + grow)])
        return out
    sole = tint(loft([ring(-0.002, 0), ring(0.001, 0.003), ring(0.001, 0.011), ring(-0.001, 0.0135)]), "#5c4a3a", 0.9)
    bed = tint(loft([ring(-0.001, 0.0125), ring(-0.001, 0.0165), ring(-0.006, 0.0195)]), lambda p, n: mix("#c9c6ba", "#f2f1ea", speck(p, 0.01)), 0.95)

    def over(u, v):
        z = -0.014 + v * 0.145 - 0.02 * (2 * u - 1) ** 2 * (1 - v)
        half = (0.0445 + 0.0045 * math.sin(max(-1, min(1, z / 0.128)) * 2.2)) * math.sqrt(max(0.0, 1 - (max(0, z) / 0.133) ** 2.6))
        a = math.pi * u
        high = (0.062 - 0.03 * v ** 1.4) * math.sqrt(max(0.0, 1 - v ** 7))
        return [-math.cos(a) * half - 0.006 * s * ease(0, 0.128, z), 0.01 + math.sin(a) ** 0.75 * high, z]
    top = grid(12, 9, over)
    solid(top, 0.004)
    tint(top, lambda p, n: mix(mix(color, "#000000", 0.3), color, 0.35 + 0.65 * speck(p, 0.012, s)), 0.95)
    edge = tint(tube([[p[0], p[1] + 0.001, p[2]] for p in (over(i / 14, 0) for i in range(15))], 0.0032, 5, steps=1), piping, 0.6)
    return [sole, bed, top, edge]


if want("white_room_slippers"):
    pair_ = [place(t, [s * 0.062, 0, 0], [0, 4 * s, 0]) for s in (1, -1) for t in slipper(s, GREEN, "#d8d2be")]
    save_set("white_room_slippers", "Felt slippers", {"Pair": pair_, "Left": slipper(1, GREEN, "#c2b48e")}, 0.6)

if want("white_room_shoes"):
    # Seven pairs, first to last, all made to one size. The game makes the early ones smaller.
    felt = []
    for s in (1, -1):
        felt += [place(t, [s * 0.052, 0, 0], [0, 4 * s, 0]) for t in shoe(s, 0, "#7f9f88", "")]
    row = {"First": pair(0, "#e8e4da", "buckle", 0.052, (4, -4)), "Second": pair(0, "#8a5638", "buckle", 0.052, (4, -4)), "Black": pair(0, "#26272b", "lace", 0.052, (4, -4)),
           "DarkBrown": pair(0, "#4a342a", "lace", 0.052, (4, -4)), "Unlaced": pair(0, "#76695c", "", 0.052, (4, -4)), "Felt": felt}
    save_set("white_room_shoes", "Shoes of one person at every age", row, 0.5)

if want("white_room_hats"):
    # Each is 0.36 wide and 0.39 deep at the brim and stands at the origin.
    snap = lambda a, r: (0.022 * math.sin(a) ** 2 - 0.012 * math.cos(a)) * max(0, (r - 0.09) / 0.09)
    felt = brimmed([[0.084, 0.012], [0.13, 0.011], [0.178, 0.012], [0.181, 0.016], [0.13, 0.017], [0.096, 0.02], [0.0955, 0.022], [0.0945, 0.049], [0.0943, 0.051], [0.09, 0.09], [0.082, 0.118], [0.064, 0.132], [0.042, 0.128], [0.02, 0.112]], "#ffffff", ("#8a8778", 0.0215, 0.05, 0.11), 0.95, snap, sides=32)
    pinch = lambda x, y, z: [x * (1 - 0.35 * ease(0.07, 0.13, y) * ease(0.0, 0.08, z)), y - 0.014 * ease(0.09, 0.12, y) * math.exp(-(x / 0.024) ** 2), z]
    bend(felt[0], pinch)
    bow = [tint(ball([0.012, 0.03, 0.034], [0.0885, 0.036, 0.0], 8, 5), "#8a8778", 0.95), tint(ball([0.014, 0.034, 0.012], [0.091, 0.036, 0.0], 7, 5), "#737061", 0.95)]
    curl = lambda a, r: 0.006 * abs(math.sin(a)) ** 2 * max(0, (r - 0.105) / 0.05)
    silk = brimmed([[0.1, 0.004], [0.14, 0.001], [0.178, 0.002], [0.181, 0.007], [0.14, 0.008], [0.109, 0.011], [0.105, 0.05], [0.102, 0.1], [0.108, 0.16], [0.116, 0.19], [0.113, 0.196], [0.06, 0.1985], [0.01, 0.199]], "#2b2d33", ("#101114", 0.012, 0.045, 0.114), 0.35, curl, sides=36)
    save_set("white_room_hats", "A soft felt hat and a silk one", {"Felt": felt + bow, "Silk": silk}, 0.45)

if want("white_room_knits"):
    # Five stacks of sweaters, a shelf's worth, each stack larger than the one before. Made where they lie.
    for i, w in enumerate((0.12, 0.16, 0.2, 0.225, 0.235)):
        d = 0.2 + w * 0.2
        for j in range(6):
            color = [BLUE, GREEN, CREAM][(i + j) % 3]
            for thing in folded(w, d, 1, 0.045, color, i * 7 + j + 1):
                place(thing, [-0.52 + i * 0.26, 0.001 + j * 0.0425, 0])
        # The top one shows its ribbed neck.
        k = w / 0.235
        ring = [[-0.52 + i * 0.26 + 0.05 * k * math.cos(math.tau * q / 18), 0.2585, -d * 0.24 + 0.03 * k * math.sin(math.tau * q / 18)] for q in range(18)]
        tint(tube(ring, 0.0075 * k, 5, closed=True, steps=1), lambda p, n, c=color: mix(mix(c, "#000000", 0.25), c, 0.5 + 0.5 * math.sin(p.x * 900)), 0.95)
        tint(ball([0.09 * k, 0.004, 0.052 * k], [-0.52 + i * 0.26, 0.2563, -d * 0.24], 14, 4), mix(color, "#000000", 0.45), 0.95)
    save("white_room_knits", "Folded sweaters in five sizes", shade=0.6)


def towels(w, d, count, thick):
    out = []
    for i in range(count):
        for thing in folded(w - i * 0.012, d, 1, thick, WHITE, i + 3):
            tone = lambda p, n: "#8ba3b0" if d / 2 - 0.034 < p.z < d / 2 - 0.016 or d / 2 - 0.047 < p.z < d / 2 - 0.041 else mix("#c9ccc8", "#f6f7f3", 0.35 + 0.65 * speck((p.x, p.y * 2, p.z), 0.02, i))
            finer_front(thing, d)
            out.append(place(tint(thing, tone, 0.95), [0, i * thick * 1.02, 0], [0, math.sin(i * 4.0) * 3, 0]))
    return out


def finer_front(thing, d):
    """Rows of points where the stripes begin and end, so that they stay straight."""
    import bmesh
    work = bmesh.new()
    work.from_mesh(thing.data)
    for z in (d / 2 - 0.016, d / 2 - 0.034, d / 2 - 0.041, d / 2 - 0.047):
        for e in (-0.0004, 0.0004):
            bmesh.ops.bisect_plane(work, geom=[*work.verts, *work.edges, *work.faces], plane_co=(0, 0, z + e), plane_no=(0, 0, 1))
    work.to_mesh(thing.data)
    work.free()


if want("white_room_linen"):
    silk = folded(0.34, 0.22, 2, 0.028, "#fafaf6", 3)
    for i in range(26):
        x = -0.155 + i * 0.0124
        silk.append(tint(tube([[x, 0.012, 0.108], [x + 0.002 * math.sin(i), 0.006, 0.122], [x + 0.003 * math.sin(i * 2.3), 0.002, 0.142]], [0.0024, 0.002, 0.0012], 3, steps=1), "#f0f0ea", 0.6))
    for thing in folded(0.1, 0.235, 1, 0.016, "#fafaf6", 6):
        silk.append(place(thing, [0.05, 0.054, 0.004], [0, 2, 0]))
    wool = folded(0.42, 0.27, 2, 0.052, "#93a3ab", 5)
    # A darned corner, woven in green.
    for i in range(6):
        for q in (0, 1):
            o = -0.02 + i * 0.008
            ends = [[-0.024, 0, o], [0.024, 0, o]] if q else [[o, 0, -0.024], [o, 0, 0.024]]
            wool.append(tint(tube([[0.12 + p[0], 0.1095 + 0.0012 * q, 0.05 + p[2]] for p in ends], 0.0028, 4, steps=1), "#6f8f78" if (i + q) % 2 else "#7f9f88", 0.95))
    # New shirts in an open box, with tissue folded over them.
    box_ = [tint(thing, "#e9ebe6", 0.9) for thing in (box([0.42, 0.006, 0.26], [0, 0, 0], 0.001, 1), box([0.42, 0.06, 0.006], [0, 0, 0.127], 0.001, 1), box([0.42, 0.06, 0.006], [0, 0, -0.127], 0.001, 1), box([0.006, 0.06, 0.25], [0.207, 0, 0], 0.001, 1), box([0.006, 0.06, 0.25], [-0.207, 0, 0], 0.001, 1))]
    def tissue(side):
        def at(u, v):
            x, z = side * (0.2 - u * 0.235), (v - 0.5) * (0.246 + 0.02 * u)
            crumple = 0.0035 * math.sin(x * 60 + z * 35 + side) + 0.003 * math.sin(z * 90 - x * 42) + 0.002 * math.sin(x * 130 + 2 * side)
            return [x, 0.055 - 0.045 * abs(2 * v - 1) ** 5 + 0.04 * ease(0, 0.35, u) + 0.006 * (side > 0) + crumple * ease(0, 0.15, u) + 0.018 * ease(0.8, 1, u) * (0.5 + 0.5 * math.sin(v * 17 + side)), z]
        sheet = solid(grid(12, 12, at), 0.0012)
        kit._outward(sheet)
        return tint(sheet, lambda p, n: mix("#d4d8d8", "#fcfdfb", 0.3 + 0.7 * speck(p, 0.012, side)), 0.8)
    box_ += [tissue(-1), tissue(1)]
    save_set("white_room_linen", "Towels, a scarf, a shawl and shirts in tissue", {"Towels": towels(0.36, 0.28, 3, 0.057), "Folded": towels(0.3, 0.2, 3, 0.052), "Roll": [t for t in rolled(0.05, 0.2, "#f2f3ee", 2)][:2], "Scarf": silk, "Shawl": wool, "Tissue": box_}, 0.5)
