"""Level 64, north and northeast: the sign yard, Hob Pickett's workshop and the old roadside sign.

The signs are drawn in tools/casino/neon_art.py. This file makes their sheet metal from the same
drawings and puts everything in its place.
"""
from casino_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "casino"))
import neon_art

neon_art.write()
METAL = lambda name: f"casino_neon_{name}"
RUST = METAL("steel")
STEEL, IRON, PLY, PINE = "#7d7a72 r0.45 m0.6", "#2c2a27 r0.6 m0.4", "suburb_ply", "#a9814f r0.7"


def at_middle(parts, rx, rz):
    """Leans parts about the origin. Each is (part, (x, y, z of its middle), turn in its own plane)."""
    a, c = math.radians(rx), math.radians(rz)
    out = []
    for part, (x, y, z), turn in parts:
        x, y = x * math.cos(c) - y * math.sin(c), x * math.sin(c) + y * math.cos(c)
        y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
        part["at"] = [rn(x), rn(y - part["size"][1] / 2), rn(z)]
        if rx or rz + turn:
            part["turn"] = [rx, 0, rn(rz + turn)]
        out.append(part)
    return out


def cut(outline, depth, mat):
    """A prism centered on its own middle, and where that middle is."""
    xs, ys = [p[0] for p in outline], [p[1] for p in outline]
    mx, my = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    return prism([[p[0] - mx, p[1] - min(ys)] for p in outline], depth, 0, 0, 0, mat), (mx, my)


def metal(sign):
    """The still parts of a sign from the yard."""
    parts = []
    for outline, paint, z, depth in sign.sheets:
        part, (x, y) = cut(outline, depth, METAL(paint))
        parts.append((part, (x, y, z), 0))
    for a, c, wide, z, mat in sign.bars:
        long = math.dist(a, c)
        parts.append((b(long, wide, wide, 0, 0, 0, METAL(mat)), ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, z), math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))))
    boxes = at_middle(parts, *sign.lean)
    xs = [p[0] for o, _, z, _ in sign.sheets for p in o]
    top = max(p[1] for o, _, z, _ in sign.sheets for p in o)
    back = math.sin(math.radians(-sign.lean[0]))
    if sign.id != "old_sign": # Props behind, so that it leans on something.
        for x in (min(xs) * 0.35, max(xs) * 0.35):
            y = top * 0.55
            boxes.append(tube([[x, y, -y * back - 0.14], [x * 1.25, 0.0, -y * back - 0.75]], 0.028, RUST, sides=5))
        boxes.append(hit((max(xs) - min(xs)) * 0.86, min(top, 2.6), 0.36, (min(xs) + max(xs)) / 2, 0, -0.14))
    return boxes


def old_sign():
    """The roadside sign, with an open service box between its legs and a ladder up to the star."""
    boxes = metal(next(s for s in neon_art.SIGNS if s.id == "old_sign"))
    teal, dark = METAL("teal"), "#1b1a18 r0.8"
    boxes += [b(0.96, 0.03, 0.56, 0, 0.08, 0, teal), b(1.0, 0.04, 0.6, 0, 0.89, 0, teal), b(0.96, 0.8, 0.03, 0, 0.1, -0.27, teal), b(0.03, 0.8, 0.56, -0.48, 0.1, 0, teal), b(0.03, 0.8, 0.56, 0.48, 0.1, 0, teal),
              b(0.92, 0.76, 0.01, 0, 0.12, -0.24, dark), b(0.05, 0.1, 0.4, -0.4, 0, 0, RUST), b(0.05, 0.1, 0.4, 0.4, 0, 0, RUST),
              b(0.03, 0.72, 0.3, -0.06, 0.12, -0.08, dark), hit(0.98, 0.93, 0.5, 0, 0, -0.06), hit(0.2, 4.0, 0.2, -1.45, 0, -0.22), hit(0.2, 4.0, 0.2, 1.45, 0, -0.22),
              hit(4.7, 2.7, 0.24, 0, 1.6, -0.11), b(0.5, 0.12, 0.5, -1.45, 0, -0.22, "suburb_concrete"), b(0.5, 0.12, 0.5, 1.45, 0, -0.22, "suburb_concrete"),
              tube([[-1.38, 1.15, -0.1], [-0.9, 0.95, -0.1], [-0.5, 0.75, -0.1]], 0.016, IRON, sides=6)]
    for x in (1.9, 2.36): # The ladder
        boxes.append(tube([[x, 0, 0.72], [x, 3.62, 0.13]], 0.024, PINE, sides=6))
    for i in range(11):
        y = 0.28 + i * 0.3
        boxes.append(tube([[1.9, y, 0.72 - y * 0.163], [2.36, y, 0.72 - y * 0.163]], 0.015, PINE, sides=6))
    boxes.append(hit(0.5, 2.0, 0.3, 2.13, 0, 0.55))
    return prop(boxes, script="casino/neon_old_sign", lods=False)


def letter(c, tall, y, mat, base=None, deep=0.12):
    """A big loose letter standing at height y, with what it stands on."""
    boxes = []
    w, strokes = neon_art.LETTERS[c]
    for stroke in strokes:
        line = [(p[0] - w / 2, p[1]) for p in neon_art.smooth(stroke, False, 0.12)]
        for piece in neon_art.thick([(p[0] * tall, p[1] * tall) for p in line], 0.2 * tall):
            for paint, z, depth, by in ((RUST, -0.045, deep * 0.7, 0), (METAL(mat), 0.006, 0.02, 0.012 * tall)):
                part, (x, my) = cut(neon_art.inset(piece, by) if by else piece, depth, paint)
                part["at"] = [rn(x), rn(y + my - part["size"][1] / 2), z]
                boxes.append(part)
    if base == "drum":
        boxes += [lathe([[0, 0], [.27, 0], [.28, .02], [.27, .04], [.27, y * .33], [.283, y * .34], [.27, y * .36], [.27, y * .65], [.283, y * .66], [.27, y * .68], [.27, y - .03], [.28, y - .01], [.27, y - 0.004], [0, y - .01]], 0, 0, -0.03, METAL("blue"), sides=18)]
    elif base == "crate":
        for k in range(4):
            boxes += [b(0.62, y / 4 - 0.02, 0.02, 0, k * y / 4 + 0.01, dz, PINE) for dz in (-0.24, 0.24)]
        boxes += [b(0.02, y / 4 - 0.02, 0.46, dx, k * y / 4 + 0.01, 0, PINE) for k in range(4) for dx in (-0.3, 0.3)] + [b(0.62, 0.02, 0.5, 0, y - 0.022, 0, PINE)]
    boxes.append(hit(max(0.24, w * tall), y + tall, 0.3 if y < 0.1 else 0.45, 0, 0, -0.03))
    return prop(boxes, script="casino/neon_letter", merge=True)


def cactus():
    boxes = []
    for x, y0, y1, r in ((0, 0, 1.9, .13),):
        boxes.append(lathe([[0, 0], [r * .8, 0], [r, .3], [r, y1 - .25], [r * .8, y1 - .08], [0, y1]], 0, 0, 0, "#3d5b3a r0.9", sides=9))
    boxes += [tube([[0.1, .75, 0], [.36, .78, 0], [.42, .92, 0], [.42, 1.35, 0]], .085, "#3d5b3a r0.9", sides=8), tube([[-0.1, 1.0, 0], [-.3, 1.02, 0], [-.36, 1.12, 0], [-.36, 1.5, 0]], .07, "#3d5b3a r0.9", sides=8)]
    return prop(boxes + [hit(.36, 1.8, .36, 0, 0, 0)], merge=True)


def tumbleweed():
    import random
    r = random.Random(3)
    parts = []
    for _ in range(26):
        a, t = r.uniform(0, 6.28), r.uniform(-1.2, 1.2)
        d = [math.cos(a) * math.cos(t), math.sin(t), math.sin(a) * math.cos(t)]
        e = [math.cos(a + 1) * math.cos(t), math.sin(t + .7), math.sin(a + 1) * math.cos(t)]
        parts.append(tube([[p[0] * .22, .24 + p[1] * .21, p[2] * .22] for p in (d, [(d[k] + e[k]) * .58 for k in range(3)], e)], .004, "#8a7350 r0.95", sides=3))
    return prop(parts, merge=True)


def dusk(w, h, y=0.0):
    return b(w, h, 0.02, 0, y, 0, "casino_neon_dusk")


def bench():
    """Three meters of steel top on drawers, with the burner at the back and the pump at the right."""
    x = [s(3.0, .06, .9, 0, .85, 0, STEEL), b(2.96, .05, .84, 0, .8, 0, WALNUT), hit(3.0, .85, .7, 0, 0, -.1)]
    for lx in (-1.4, 1.4):
        x += [b(.08, .85, .08, lx, 0, dz, WALNUT) for dz in (-.36, .36)]
    x += [b(.62, .62, .74, -1.06, .16, -.02, METAL("aqua")), b(.62, .5, .7, 1.06, .1, -.04, IRON)]
    x += [b(.56, .17, .02, -1.06, .2 + i * .195, .355, CREAM) for i in range(3)] + [b(.14, .015, .025, -1.06, .29 + i * .195, .37, BRASS) for i in range(3)]
    # paper
    x += [b(1.02, .003, .72, -.5, .911, .08, "#ddd3b8 r0.95"), b(.2, .02, .03, -.98, .911, -.25, BRASS), b(.2, .02, .03, -.02, .911, .42, BRASS)]
    # ribbon burner
    x += [b(.66, .05, .05, -.5, .955, -.3, BRASS), b(.05, .05, .05, -.76, .91, -.3, IRON), b(.05, .05, .05, -.24, .91, -.3, IRON), tube([[-.84, .98, -.3], [-.95, .96, -.33], [-1.0, .92, -.4], [-1.0, .7, -.46]], .012, "#a5281c r0.6")]
    # torch
    x += [tube([[.12, .912, -.06], [.12, .965, -.06]], .012, BRASS), cyl(.09, .012, .12, .911, -.06, IRON)]
    # the manifold: a back rail with glass pipe, a stand for the sign, the gauge and gas bulbs
    x += [b(1.62, .05, .04, .7, 1.9, -.4, WALNUT), b(.05, 1.0, .04, -.08, .91, -.4, WALNUT), b(.05, 1.0, .04, 1.44, .91, -.4, WALNUT),
          tube([[.0, 1.8, -.37], [1.36, 1.8, -.37]], .011, "#cfdedb r0.1"), tube([[1.12, 1.8, -.37], [1.12, 1.58, -.36]], .009, "#cfdedb r0.1"), tube([[1.32, 1.8, -.37], [1.36, 1.5, -.37], [1.36, .95, -.37]], .012, "#a5281c r0.6")]
    x += [b(.8, .012, .012, .36, y, -.36, IRON) for y in (1.16, 1.62)]
    for i, c in enumerate(("#ff8a6a", "#8ab0ff", "#ffc8a0", "#d0ccff")):
        gx = .1 + i * .24
        x += [sph(.11, .13, .11, gx, 1.96, -.4, c + " r0.1"), tube([[gx, 1.97, -.4], [gx, 1.8, -.37]], .007, "#cfdedb r0.1"), cyl(.03, .03, gx, 1.88, -.36, BRASS)]
    # the switch
    x += [b(.16, .2, .1, 1.32, .91, .02, IRON), b(.1, .1, .006, 1.32, .96, .073, CREAM)]
    # clutter: corks, a file, a pencil, a blow hose, goggles
    x += [cyl(.028, .03, -1.3 + .05 * i, .911, .3 - .02 * (i % 2), "#b98a56 r0.9") for i in range(4)] + [b(.26, .012, .02, -1.24, .911, .12, STEEL), tube([[.2, .918, .3], [.34, .918, .2], [.5, .918, .3], [.42, .918, .4], [.3, .918, .36], [.3, .918, .24], [.6, .918, .1]], .006, "#c98a3a r0.6", sides=6),
          cyl(.07, .03, .75, .911, .22, "#1d3a30 r0.1"), cyl(.07, .03, .84, .911, .22, "#1d3a30 r0.1"), b(.03, .012, .02, .795, .925, .22, IRON)]
    return prop(x, script="casino/neon_bench", merge=True)


def shelf():
    """Spare glass above, transformers below."""
    x = [b(.05, 2.0, .4, dx, 0, 0, WALNUT) for dx in (-.85, .85)] + [b(1.66, .035, .4, 0, y, 0, WALNUT) for y in (.12, .55, .945, 1.245, 1.96)] + [b(1.7, 1.9, .02, 0, .1, -.2, WALNUT)]
    for i, y in ((0, .155), (1, .155), (2, .155), (0, .585), (1, .585)):
        x += [b(.34, .3, .22, -.52 + i * .5, y, .02, IRON, r=.02)] + [cyl(.05, .06, -.52 + i * .5 + d, y + .29, .02, "#d9d2c0 r0.3") for d in (-.1, .1)]
    x += [b(.34, .32, .2, .3, .98, 0, IRON, r=.02)] + [cyl(.05, .07, .3 + d, 1.3 - .0, 0, "#d9d2c0 r0.3") for d in (-.11, .11)]
    x += [b(.34, .24, .28, -.5, .98, 0, "#8a6a40 r0.9"), b(.2, .1, .002, -.5, 1.04, .142, CREAM)]
    for i in range(14): # Straight stock, standing.
        x += [tube([[.14 + i * .045, 1.29, -.05 + .05 * (i % 3)], [.16 + i * .043, 1.93, -.1 + .03 * (i % 3)]], .007, ("#cfdedb r0.1", "#c4e0c2 r0.2", "#ecd0d4 r0.2")[i % 3], sides=5)]
    x += [b(.62, .1, .02, .46, 1.28, .14, WALNUT), hit(1.75, 2.0, .28, 0, 0, -.07)]
    return prop(x, script="casino/neon_rack", merge=True)


def gas_rack():
    x = [b(1.4, .05, .3, 0, 1.24, .02, WALNUT), b(1.4, .75, .03, 0, 1.2, -.02, WALNUT), b(1.3, .1, .28, 0, .02, .02, WALNUT), b(1.3, .05, .02, 0, .86, .15, BRASS)]
    for i, c in enumerate(("coral", "blue", "cream", "aqua")):
        gx = (i - 1.5) * .3
        x += [lathe([[0, 0], [.105, 0], [.11, .02], [.11, .86], [.09, .95], [.04, 1.0], [.035, 1.05], [0, 1.05]], gx, .12, .02, METAL(c), sides=14), cyl(.05, .04, gx, 1.15, .02, BRASS)]
        x += [b(.2, .42, .012, gx, 1.38, .06, "#14121c r0.35"), b(.22, .07, .012, gx, 1.295, .115, "#7c1e26 r0.4"), tube([[gx, 1.4, .07], [gx, 1.4, .13]], .007, IRON, sides=6), tube([[gx + .055 * math.sin(24.2), 1.684, .07], [gx + .055 * math.sin(24.2), 1.684, .13]], .007, IRON, sides=6)]
    return prop(x + [hit(1.4, 1.9, .3, 0, 0, .02)], script="casino/neon_things", merge=True)


def paint_desk():
    x = [s(1.2, .04, .6, 0, .74, 0, WALNUT), *splayed_legs(1.2, .6, .74), hit(1.1, .7, .5, 0, 0, 0)]
    paints = ["#ece2c8", "#c8452f", "#dd7a2c", "#e0b040", "#2fa39b", "#23407a", "#3a1730", "#17130f"]
    for i, c in enumerate(paints):
        px, pz = -.46 + (i % 4) * .15, -.16 + (i // 4) * .16
        x += [cyl(.095, .1, px, .78, pz, "#a8a49a r0.35 m0.7"), cyl(.082, .003, px, .881, pz, c + " r0.15"), b(.05, .05, .002, px, .8, pz + .0485, c + " r0.5")]
    x += [lathe([[0, 0], [.04, 0], [.045, .12], [.04, .12], [.036, .01], [0, .01]], .3, .78, -.12, CREAM, sides=14)]
    x += [tube([[.3 + .012 * k, .79, -.12], [.3 + .035 * k, 1.05, -.14 + .02 * abs(k)]], .004, PINE, sides=5) for k in (-2, -1, 0, 1, 2)] + [cyl(.016, .035, .3 + .037 * k, 1.045, -.14 + .02 * abs(k), INK) for k in (-2, -1, 0, 1, 2)]
    x += [b(.3, .006, .22, .3, .781, .14, "#b9a67c r0.9", turn=[0, 12, 0]), b(.5, .012, .03, .1, .785, .2, "#d9a441 r0.5", turn=[0, 20, 0])]
    return prop(x, merge=True)


def easel():
    x = [tube([[-.5, 0, .14], [-.14, 1.95, -.04]], .022, PINE, sides=6), tube([[.5, 0, .14], [.14, 1.95, -.04]], .022, PINE, sides=6), tube([[0, 0, -.55], [0, 1.9, -.06]], .022, PINE, sides=6),
         b(1.12, .04, .1, 0, .93, .13, PINE), b(1.1, .8, .02, 0, .98, .07, "#b7aa8c r0.9", turn=[-7, 0, 0]), hit(.9, 1.7, .3, 0, 0, -.05)]
    return prop(x, script="casino/neon_paint", merge=True)


PROPS = {f"casino_neon_{s.id}": prop(metal(s), script="casino/neon_sign", merge=True) for s in neon_art.SIGNS if s.id != "old_sign"}
PROPS |= {
    "casino_neon_old_sign": old_sign(),
    "casino_neon_bench": bench(),
    "casino_neon_shelf": shelf(),
    "casino_neon_gas_rack": gas_rack(),
    "casino_neon_paint_desk": paint_desk(),
    "casino_neon_easel": easel(),
    "casino_neon_cactus": cactus(),
    "casino_neon_tumbleweed": tumbleweed(),
    "casino_neon_hooks": prop([b(6.7, 1.95, .03, 0, .95, .02, "#1b2030 r0.8"), b(6.8, .05, .05, 0, 2.9, .03, WALNUT), b(6.8, .05, .05, 0, .92, .03, WALNUT)]
        + [cyl(.014, .05, (i % 4 - 1.5) * 1.62 + d, (2.3, 1.45)[i // 4] + .3, .05, BRASS, turn=[90, 0, 0]) for i in range(8) for d in (-.12, .12)], script="casino/neon_hooks", merge=True),
    "casino_neon_patterns": prop([b(2.1, 1.5, .012, 0, .95, 0, "school_cork"), *[b(2.16, .04, .03, 0, y, .005, WALNUT) for y in (.92, 2.44)], *[b(.04, 1.56, .03, x, .92, .005, WALNUT) for x in (-1.07, 1.07)]], script="casino/neon_things", merge=True),
    "casino_neon_table": prop([s(1.15, .04, .5, 0, .74, 0, WALNUT), *splayed_legs(1.15, .5, .74), b(1.05, .03, .42, 0, .3, 0, WALNUT), b(.3, .12, .22, -.3, .33, 0, "#8a6a40 r0.9"), b(.26, .04, .2, .2, .33, 0, CREAM), b(.24, .03, .19, .21, .37, .01, CORAL)], merge=True),
    "casino_neon_radio": prop([b(.4, .22, .16, 0, .02, 0, CORAL, r=.03), b(.2, .15, .004, -.07, .055, .081, CREAM), *[b(.19, .006, .004, -.07, .07 + i * .02, .084, "#a59a78 r0.6") for i in range(6)], cyl(.07, .006, .13, .165, .081, "#ffdf9a g0.5", turn=[90, 0, 0]),
        *[tube([[x, .03, 0], [x * 1.12, 0, 0]], .008, BRASS, sides=6) for x in (-.15, .15)]], script="casino/neon_things", merge=True),
    "casino_neon_coffee": prop([b(.22, .03, .22, 0, 0, 0, INK, r=.01), lathe([[0, 0], [.075, 0], [.085, .02], [.08, .1], [.05, .17], [.045, .2], [.055, .22], [0, .225]], 0, .03, 0, "#8fb0ac r0.08 m0.3", sides=18), cyl(.03, .02, 0, .25, 0, INK), tube([[.075, .06, 0], [.13, .08, 0], [.13, .17, 0], [.055, .19, 0]], .008, INK, sides=6),
        *[cyl(.076, .08, x, 0, z, c + " r0.3") for x, z, c in ((-.2, .03, "#2fa39b"), (-.21, -.07, "#ecdcb6"))]], script="casino/neon_things", merge=True),
    "casino_neon_apron": prop([b(.12, .05, .02, 0, .05, .01, WALNUT), tube([[0, .075, .02], [0, .075, .07]], .008, BRASS, sides=6)], script="casino/neon_things", merge=True),
    "casino_neon_tape": prop([b(.44, .33, .14, 0, 0, 0, TEAL, r=.015), b(.4, .2, .006, 0, .1, .072, "#c9bfa6 r0.4 m0.3"), *[b(.045, .02, .015, x, .035, .075, CREAM) for x in (-.12, -.06, 0, .06)], cyl(.02, .02, 0, .115, .08, CHROME, turn=[90, 0, 0])], script="casino/neon_things", merge=True),
    "casino_neon_chair": prop([*[tube([[x, .02, .28], [x, .42, .24], [x, .46, -.2], [x, .98, -.42]], .013, CHROME, sides=6) for x in (-.27, .27)], *[tube([[x, .02, -.3], [x, .42, .1], [x, .62, .24], [x, .64, -.24]], .011, CHROME, sides=6) for x in (-.29, .29)],
        *[b(.54, .008, .055, 0, .425 + .0045 * i, .2 - i * .072, (TURQUOISE, CREAM)[i % 2]) for i in range(6)], *[b(.54, .055, .008, 0, .52 + i * .075, -.225 - i * .032, (TURQUOISE, CREAM)[i % 2], turn=[-23, 0, 0]) for i in range(6)], hit(.56, .42, .5, 0, 0, 0)],
        script="casino/neon_chair", seats=[{"at": [0, .45, 0], "size": [.6, 1.0, .6]}], merge=True),
    "casino_neon_perch": prop([*[tube([[x, 0, .55], [x * .75, 1.5, .12]], .022, PINE, sides=6) for x in (-.3, .3)], *[tube([[x, 0, -.5], [x * .75, 1.5, -.1]], .02, PINE, sides=6) for x in (-.3, .3)], b(.5, .035, .34, 0, 1.5, 0, PINE),
        *[b(.56 - i * .035, .03, .13, 0, .27 + i * .3, .475 - i * .087, PINE) for i in range(4)], b(.36, .003, .22, 0, 1.536, 0, CORAL), hit(.5, 1.5, .7, 0, 0, 0)], seats=[{"at": [0, 1.54, 0], "size": [.7, 1.9, 1.1]}], merge=True),
    "casino_neon_flip_stand": prop([*[tube([[x, 0, .22], [x * .7, 1.75, -.02]], .016, IRON, sides=6) for x in (-.32, .32)], tube([[0, 0, -.4], [0, 1.72, -.04]], .016, IRON, sides=6), b(.62, .03, .06, 0, .84, .09, IRON), b(.6, .84, .015, 0, .87, .045, WALNUT, turn=[-7, 0, 0]), hit(.6, 1.6, .3, 0, 0, 0)], merge=True),
    "casino_neon_ground_yard": prop([b(11.85, .02, 9.85, 0, 0, 0, METAL("gravel"))], merge=True),
    "casino_neon_ground_lane": prop([b(7.75, .02, 9.75, 0, 0, 0, METAL("gravel"))], merge=True),
    "casino_neon_curb": prop([b(8.7, .05, .16, 0, 0, 0, "suburb_concrete")], merge=True),
    "casino_neon_pavers": prop([b(.62 + .1 * math.sin(i * 2.7), .03, .5 + .08 * math.cos(i * 1.9), i * .78 - 5.4, 0, .16 * math.sin(i * 1.7), "suburb_concrete", turn=[0, 14 * math.sin(i * 3.1), 0]) for i in range(15)], merge=True),
    "casino_neon_dusk_north": prop([dusk(11.8, 5.18)], merge=True),
    "casino_neon_dusk_lane": prop([dusk(7.8, 5.18)], merge=True),
    "casino_neon_dusk_east": prop([dusk(9.95, 5.18)], merge=True),
    # Beside and above the way through, z -9.4 to -7.4 on the wall at x 8.
    "casino_neon_dusk_way": prop([b(5.4, 5.18, .02, 2.25, 0, 0, "casino_neon_dusk"), b(2.35, 5.18, .02, -3.63, 0, 0, "casino_neon_dusk"), b(2.02, 2.66, .02, -1.45, 2.52, 0, "casino_neon_dusk")], merge=True),
    "casino_neon_lining": prop([b(w, 2.9, .02, x, 0, z, PLY) if not side else b(.02, 2.9, w, x, 0, z, PLY) for w, x, z, side in ((7.6, 0, -4.82, 0), (7.6, 0, 4.82, 0), (9.6, -3.86, 0, 1))]
        + [b(7.7, .09, .03, 0, 2.9, z, WALNUT) for z in (-4.81, 4.81)] + [b(.03, .09, 9.6, -3.85, 2.9, 0, WALNUT)] + [b(7.7, 2.2, .02, 0, 2.98, -4.82, PAPER)]
        # Bare rafters, for the smoke to go out of and the evening to come in by.
        + [b(7.75, .2, .1, 0, 3.55, z, PINE) for z in (-3.9, -1.95, 0, 1.95, 3.9)] + [b(.09, .16, 9.65, x, 3.75, 0, PINE) for x in (-1.9, 1.9)], merge=True),
    # The shed's face toward the yard: painted boards, posts and a tin awning over the wide opening.
    "casino_neon_shed": prop([b(.12, 3.5, .12, .09, 0, z, METAL("cream")) for z in (-4.75, -3.5, -1.9, .32, 3.48, 4.8)]
        + [b(1.3, .03, 3.9, .7, 2.86, 1.9, METAL("coral"), turn=[0, 0, -9]), *[b(1.3, .05, .05, .7, 2.89, .05 + i * .46, METAL("coral"), turn=[0, 0, -9]) for i in range(9)], *[tube([[.1, 2.2, z], [1.15, 2.76, z]], .02, RUST, sides=6) for z in (.2, 3.6)], b(.1, .14, 9.7, .08, 3.5, 0, METAL("cream"))], merge=True),
    "casino_neon_pendant": prop([tube([[0, 5.19 - 2.6, 0], [0, .24, 0]], .006, INK, sides=5), lathe([[.02, .26], [.06, .22], [.24, .03], [.25, .0]], 0, 0, 0, TEAL, sides=20), lathe([[.235, .0], [.05, .2], [.0, .2]], 0, 0, 0, "#ffe2b0 g0.7", sides=20), sph(.09, .11, .09, 0, .04, 0, BULB, sides=12)], merge=True),
    "casino_neon_rug": prop([b(2.6, .012, .9, 0, 0, 0, "#1f2a2c r0.95", r=.005)], merge=True),
    "casino_neon_bin": prop([lathe([[0, .01], [.16, .01], [.2, .42], [.19, .42], [.155, .03], [0, .03]], 0, 0, 0, METAL("teal"), sides=16, solid=True), *[tube([[.02 * i - .06, .1, .03 * (i % 3) - .03], [.05 * i - .12, .52 + .03 * (i % 2), .05 * (i % 3) - .05]], .007, "#cfdedb r0.1", sides=5) for i in range(6)]], merge=True),
}
PROPS["casino_neon_dusk_way_west"] = prop([{**q, "at": [-q["at"][0], q["at"][1], 0]} for q in PROPS["casino_neon_dusk_way"]["boxes"]], merge=True)
# The chair looks at this row of letters. Each stands farther away, and larger.
CHAIR, LOOK = (15.9, -6.35), 57 # Where, and degrees west of north.
_u = (-math.sin(math.radians(LOOK)), -math.cos(math.radians(LOOK)))
_r = (-_u[1], _u[0])
IVY = []
for c, far, side, paint, base in (("I", 2.7, -.175, "coral", "drum"), ("V", 4.4, -.02, "cream", "crate"), ("Y", 6.2, .165, "aqua", "crate")):
    tall, y = .155 * far, 1.19 - .118 * far
    IVY.append((c, CHAIR[0] + far * _u[0] + far * side * _r[0], CHAIR[1] + far * _u[1] + far * side * _r[1], tall, y))
    PROPS[f"casino_neon_letter_{c.lower()}"] = letter(c, tall, y, paint, base)
LOOSE = [("K", 1.5, 0.02, "red"), ("7", 1.25, .02, "yellow"), ("G", 1.0, .02, "pink"), ("&", .9, .02, "white")]
for c, tall, y, paint in LOOSE:
    PROPS[f"casino_neon_letter_{ {'&': 'and'}.get(c, c.lower()) }"] = letter(c, tall, y, paint)

SAYS = {
    "slipper": "Every bride on the highway had her picture taken in it. Size four hundred.",
    "horse": "He has been about to come down since 1949.",
    "martini": "The olive always worked. Everything else took turns.",
    "motel": "The NO burned out the first winter. Business was never better.",
    "duck": "He tipped his hat to every car, and some of them waved.",
    "lamp": "Three wishes, and one of them was always for more ice.",
    "diver": "She dives every three seconds and has never once been wet.",
    "rocket": "It was going to the moon. There was a two-drink minimum.",
}


def place():
    n = 3
    yard = lambda id, x, z, yaw, box, stand, color, wide, on_=False: P(f"neon_{id}", f"casino_neon_{id}", x, z, yaw, art=id, box_at=list(box), stand=stand, color=color, wide=wide, first_words=SAYS[id], on=on_)
    props = [
        P("neon_ground_yard", "casino_neon_ground_yard", 13.93, -9.93), P("neon_ground_lane", "casino_neon_ground_lane", 4.02, -10.0),
        P("neon_curb", "casino_neon_curb", 15.6, -4.95), P("neon_pavers", "casino_neon_pavers", 6.6, -8.35),
        P("neon_dusk_north", "casino_neon_dusk_north", 13.95, -14.82), P("neon_dusk_lane", "casino_neon_dusk_lane", 4.0, -14.82), P("neon_dusk_east", "casino_neon_dusk_east", 19.82, -9.85, -90),
        P("neon_dusk_south", "casino_neon_dusk_lane", 4.0, -5.12, 180),
        # Facing east, local +x runs north. Facing west, it runs south.
        P("neon_dusk_way_yard", "casino_neon_dusk_way", 8.13, -9.85, 90), P("neon_dusk_way_lane", "casino_neon_dusk_way_west", 7.87, -9.85, -90),
        yard("horse", 10.7, -13.75, 8, (1.15, .95, .22), .95, "#ffe0c0", 4.2),
        yard("lamp", 9.15, -11.35, 90, (-1.15, .9, .3), .9, "#ffb04a", 3.6, True),
        yard("slipper", 18.75, -9.35, -84, (.35, .85, .4), .85, "#ff5fae", 4.4),
        yard("martini", 18.75, -6.35, -62, (-.62, 1.0, .25), 1.0, "#38dcd8", 3.8, True),
        yard("diver", 1.95, -13.85, 0, (1.55, 1.0, 0), 1.0, "#38d0dc", 4.2, True),
        yard("motel", 5.75, -13.85, 0, (1.55, 1.0, 0), 1.0, "#ff6a4a", 4.0, True),
        yard("duck", 2.5, -6.1, 180, (.85, .95, .35), .95, "#ffb93a", 3.4),
        yard("rocket", 5.6, -6.05, 180, (1.2, 1.0, 0), 1.0, "#ff6a4a", 3.6),
        P("neon_old_sign", "casino_neon_old_sign", 15.55, -13.15, -6),
        *[P(f"neon_letter_{c.lower()}", f"casino_neon_letter_{c.lower()}", x, z, round(math.degrees(math.atan2(CHAIR[0] - x, CHAIR[1] - z)), 1), letter=c, warm=True, at=[0, rn(y), 0], tall=rn(tall)) for c, x, z, tall, y in IVY],
        P("neon_letter_k", "casino_neon_letter_k", 13.3, -14.2, 12, letter="K", at=[0, .02, 0], tall=1.5),
        P("neon_letter_7", "casino_neon_letter_7", 19.2, -11.9, -70, letter="7", at=[0, .02, 0], tall=1.25),
        P("neon_letter_g", "casino_neon_letter_g", .75, -11.3, 100, letter="G", at=[0, .02, 0], tall=1.0),
        P("neon_letter_and", "casino_neon_letter_and", 7.35, -6.0, -120, letter="&", at=[0, .02, 0], tall=.9),
        P("neon_chair", "casino_neon_chair", *CHAIR, 180 + LOOK),
        P("neon_perch", "casino_neon_perch", 13.2, -5.75, 180),
        P("neon_cactus_a", "casino_neon_cactus", 18.9, -13.9, 20), P("neon_cactus_b", "casino_neon_cactus", 7.45, -14.35, -40, scale=.8), P("neon_cactus_c", "casino_neon_cactus", .55, -5.6, 70, scale=.7),
        P("neon_tumbleweed_a", "casino_neon_tumbleweed", 12.8, -12.6, 0, .02), P("neon_tumbleweed_b", "casino_neon_tumbleweed", 4.0, -12.7, 80, .02, scale=.75), P("neon_tumbleweed_c", "casino_neon_tumbleweed", 17.1, -5.6, 140, .02, scale=.85),
        # The workshop
        P("neon_lining", "casino_neon_lining", -4.02, -10.0), P("neon_shed", "casino_neon_shed", .1, -10.0),
        P("neon_bench", "casino_neon_bench", -4.2, -10.6, 0), P("neon_rug", "casino_neon_rug", -4.2, -9.55, 0, .003),
        P("neon_hooks", "casino_neon_hooks", -4.0, -14.8), P("neon_patterns", "casino_neon_patterns", -7.82, -11.2, 90, thing="patterns"), P("neon_gases", "casino_neon_gas_rack", -7.6, -8.4, 90, thing="gases"),
        P("neon_shelf", "casino_neon_shelf", -5.2, -5.42, 180), P("neon_table", "casino_neon_table", -7.1, -5.5, 180),
        P("neon_radio", "casino_neon_radio", -6.85, -5.45, 180, .78, thing="radio"), P("neon_coffee", "casino_neon_coffee", -7.38, -5.45, 180, .78, thing="coffee"),
        P("neon_apron", "casino_neon_apron", -3.9, -5.15, 180, 1.68, thing="apron"), P("neon_paint_desk", "casino_neon_paint_desk", -2.95, -5.5, 180), P("neon_easel", "casino_neon_easel", -1.35, -5.7, 200),
        P("neon_bin", "casino_neon_bin", -2.35, -10.9),
        P("neon_tape", "casino_neon_tape", -2.62, -5.42, 180, .78, thing="tape"),
        P("neon_lamp_bench", "casino_neon_pendant", -4.7, -10.35, 0, 2.6), P("neon_lamp_paint", "casino_neon_pendant", -2.1, -6.3, 0, 2.6), P("neon_lamp_door", "casino_neon_pendant", 1.0, -9.35, 0, 2.6),
        P("neon_flip_stand", "casino_neon_flip_stand", .85, -10.35, 90), P("neon_flip_chart", "document", .93, -10.35, 90, 1.29, text="casino_neon/histories", standing=True, fixed=True),
        P("neon_note_bench", "document", -5.42, -10.42, 20, .912, text="casino_neon/bending"), P("neon_note_flasher", "document", -3.32, -5.33, 170, .782, text="casino_neon/painter"),
        P("neon_note_old", "document", -4.72, -5.4, 175, 1.265, text="casino_neon/old_sign"),
        sign("neon_shed_sign", .2, -11.9, 90, 3.72, "H. PICKETT", 2.6, .62, small="NEON BENT AND MENDED", style="neon", ink="#ff6a4a"),
        sign("neon_yard_sign", 8.16, -8.4, 90, 2.72, "SIGN YARD", 2.3, .56, small="MIND YOUR HEAD. SOME OF THEM ARE LIVE", style="plain", board="#17585c", chase=0),
    ]
    height = 5.2
    walls = [{"id": "neon_shed_front", "from": [0, -15], "to": [0, -5], "material": METAL("aqua"), "height": height, "thickness": .14, "openings": [gap("side", 2.3, 1.35, 2.3), gap("front", 6.9, 3.0, 2.6)]}]
    l = lambda id, x, z, y, e, r, c: Lt(f"neon_{id}", x, z, y, (.2, .2), e, r, c, panel=False)
    lights = [
        l("bench", -4.5, -9.9, 2.5, 1.3, 6.0, WARM), l("bench_right", -2.0, -11.9, 3.2, .8, 5.5, WARM), l("wall", -5.4, -13.2, 3.4, .8, 5.5, WARM), l("paint", -2.6, -6.6, 2.55, 1.1, 5.0, WARM), l("corner", -6.6, -7.0, 3.0, .9, 5.0, WARM),
        l("door", 1.2, -9.3, 2.5, .9, 5.0, WARM), l("lane", 4.6, -9.8, 4.6, .9, 8.0, "#a79cff"), l("lane_north", 3.8, -12.2, 3.0, .6, 5.0, "#ffb7a0"),
        l("yard_west", 11.2, -10.6, 4.6, .9, 7.5, "#a79cff"), l("yard_east", 16.6, -9.6, 4.6, 1.0, 8.0, "#a79cff"), l("yard_glow", 13.4, -12.0, 2.6, .55, 5.5, "#ffb088"), l("yard_south", 14.0, -6.4, 3.6, .6, 6.5, "#ffa9a0"),
    ]
    return {"props": on(n, *props), "walls": on(n, *walls), "lights": on(n, *lights)}


VIEWS = [{"name": name, "level": 64, "at": [x, y, z], "yaw": yaw, "pitch": pitch} for name, x, y, z, yaw, pitch in (
    ("yard", 12.2, 1.67, -4.2, -22, 6), ("yard_far", 14.8, 1.67, -1.5, 0, 6), ("old_sign", 15.2, 1.67, -8.6, 0, 14), ("west", 14.4, 1.67, -10.4, 72, 5), ("east", 13.2, 1.67, -8.2, -90, 4),
    ("lane", 7.2, 1.67, -8.6, 58, 6), ("lane_south", 3.4, 1.67, -9.6, 208, 4), ("shed", 4.6, 1.67, -9.4, 90, 4), ("workshop", -1.0, 1.67, -7.2, 55, -4), ("workshop_south", -5.0, 1.67, -8.3, 205, -6), ("chair", CHAIR[0], 1.19, CHAIR[1], LOOK, -3))]
VIEWS += [{"name": f"use_{name}", "level": 64, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True} for name, node in (("bench", "NeonBench"), ("paint", "NeonEasel"))]
