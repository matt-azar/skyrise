"""The laboratory, [8,-9,20,-2.5]: Miss Oona Vale's. Slate benches, birch cupboards, glass,
gas and small warm lamps. North wall: sink, cabbage water, the still, incubator, autoclave,
icebox, jars. East, under the windows: microscope and blood types. South: Dr. Pym's hutch, the
desk and the cardiogram. The island holds the centrifuge, the balance and the climbing inks.
"""
from hospital_kit import *

SLATE = "#23262a r0.35"
DARK = "#1c1a19 r0.7"
CORK = "#a87a4c r0.95"
_cyl = cyl


def cyl(d, h, x, y, z, mat, **more):
    """Thin upright rods and tubes need few sides."""
    if more or d > .05:
        return _cyl(d, h, x, y, z, mat, **more)
    return lathe([[0, 0], [d / 2, 0], [d / 2, h], [0, h]], x, y, z, mat, 8 if d < .02 else 12)


RED_RUBBER = "#7a3a26 r0.8"
BLUE = "#132f98 r0.12 a0.94"
AMBER = "#54260f r0.12 a0.94"
TOP = .86  # Underside of the slate. The top is at 0.9.

# Glass ----------------------------------------------------------------------------
CONE = [[0, 0], [.044, 0], [.049, .005], [.047, .014], [.018, .088], [.015, .1], [.015, .122], [.019, .127]]
ROUND = [[0, 0], [.02, .004], [.038, .018], [.047, .04], [.045, .062], [.033, .08], [.017, .092], [.013, .1], [.013, .14], [.017, .144]]
BEAKER = [[0, 0], [.034, 0], [.038, .004], [.038, .1], [.042, .106]]
BOTTLE = [[0, 0], [.027, 0], [.03, .004], [.03, .082], [.026, .092], [.013, .1], [.012, .116], [.016, .118], [.016, .126]]
JAR = [[0, 0], [.044, 0], [.048, .005], [.048, .11], [.044, .118], [.044, .124]]


def vessel(shape, x, y, z, size=1.0, mat=GLASS, fill=None, up_to=.5, sides=10):
    """A glass, and what is in it up to a part of its height."""
    parts = [lathe([[p[0] * size, p[1] * size] for p in shape], x, y, z, mat, sides)]
    if fill:
        top, inner = shape[-1][1] * up_to, []
        for a, c in zip(shape, shape[1:]):
            inner.append([max(a[0] - .002, 0) * size, a[1] * size + (.002 if a[1] == 0 else 0)])
            if c[1] >= top:
                r = a[0] + (c[0] - a[0]) * (top - a[1]) / max(c[1] - a[1], 1e-6)
                inner += [[max(r - .002, 0) * size, top * size], [0, top * size]]
                break
        parts.append(lathe(inner, x, y, z, fill, sides))
    return parts


def bottle(x, y, z, size=1.0, mat=BLUE, label=True, stopper=True, sides=10):
    parts = vessel(BOTTLE, x, y, z, size, mat, sides=sides)
    if stopper:
        parts += [cyl(.022 * size, .012 * size, x, y + .124 * size, z, mat), sph(.03 * size, .026 * size, .03 * size, x, y + .134 * size, z, mat, 6)]
    if label:
        parts.append(b(.04 * size, .036 * size, .0015, x, y + .032 * size, z + .0302 * size, PAPER))
    return parts


# Benches --------------------------------------------------------------------------
def bench(bays, d=.7, top=SLATE, hole=None, back=True):
    """Drawers, cupboards and knee room, as in lab_bench.gd: "d0.5 c0.6 k0.7"."""
    bays = [(q[0], float(q[1:])) for q in bays.split()]
    w = sum(q[1] for q in bays)
    f = .308  # The front of the frame, wherever the back is: the drawers are at .31.
    rear = .35 - d
    deep = f - rear - .02
    mid = f - deep / 2
    if hole:  # A sink set in the slate: (x, z, width, depth).
        hx, hz, hw, hd = hole
        tops = [b(hx - hw / 2 + w / 2 + .01, .04, d, (-w / 2 - .01 + hx - hw / 2) / 2, TOP, 0, top, .006), b(w / 2 + .01 - hx - hw / 2, .04, d, (w / 2 + .01 + hx + hw / 2) / 2, TOP, 0, top, .006),
                b(hw + .02, .04, d / 2 + hz - hd / 2, hx, TOP, (-d / 2 + hz - hd / 2) / 2, top, .006), b(hw + .02, .04, d / 2 - hz - hd / 2, hx, TOP, (d / 2 + hz + hd / 2) / 2, top, .006)]
    else:
        tops = [b(w + .02, .04, d, 0, TOP, .35 - d / 2, top, .008)]
    parts = [hit(w, .9, d - .02, 0, 0, .35 - d / 2), *tops, b(w - .04, .1, deep - .08, 0, 0, mid - .02, DARK)]
    x = -w / 2
    for kind, bw in bays:
        cx = x + bw / 2
        if kind == "d":
            parts.append(b(bw, TOP - .1, deep, cx, .1, mid, BIRCH))
        elif kind == "c":
            sides = [(e, .56 if hole and abs(e - hole[0]) < hole[2] / 2 + .02 else TOP - .1) for e in (x + .009, x + bw - .009)]  # Lower under a sink.
            parts += [*[b(.018, high, deep, e, .1, mid, BIRCH) for e, high in sides], b(bw, .018, deep, cx, .1, mid, BIRCH), b(bw, TOP - .1, .014, cx, .1, mid - deep / 2 + .007, BIRCH)]
            if not (hole and abs(cx - hole[0]) < bw / 2):
                parts += [b(bw - .03, .016, deep - .1, cx, .46, mid - .03, BIRCH)]
                n = max(int(bw / .13), 2)
                for i in range(n):
                    bx = cx + (i - (n - 1) / 2) * .125
                    parts += vessel([CONE, BEAKER, ROUND][i % 3], bx, .476, mid, 1.15, sides=8) if i % 2 else bottle(bx, .476, mid, 1.3, sides=8)
                    parts += bottle(bx, .118, mid + .02, 1.7, [AMBER, BLUE][i % 2], sides=8)
            else:
                parts += [tube([[0, .56, 0], [0, .3, 0], [.05, .24, 0], [.1, .3, 0], [.1, .34, -.1], [.1, .34, -.24]], .022, STEEL, cx, .1, .02, 10), lathe([[0, 0], [.09, 0], [.12, .22], [.125, .22], [.125, .23], [.11, .23], [.08, .01], [0, .01]], cx - .16, .118, .05, COBALT)]
        elif back:
            parts.append(b(bw, TOP - .1, .018, cx, .1, rear + .03, BIRCH))
        x += bw
    return parts


def tiles_behind(w):
    """A cobalt line of trim where a bench meets the wall."""
    return [b(w, .03, .012, 0, .9, -.345, COBALT, .004)]


BENCHES = {
    "sink": ("d0.45 c0.62 c0.5 d0.43", ["corks", "string", "gloves", "pencils", "tubing", "marbles"]),
    "cabbage": ("d0.5 c0.6 k0.6 d0.5", ["biscuits", "spoons", "labels", "glass", "thermometers", "tickets"]),
    "still": ("c0.6 d0.5 c0.6 d0.5", ["glass", "tubing", "corks", "cards", "string", "photograph"]),
    "microscope": ("d0.45 k1.1 d0.45", ["labels", "stamps", "spoons", "pencils", "marbles", "string"]),
    "blood": ("c0.55 k1.1 d0.55", ["labels", "corks", "gloves"]),
    "desk": ("k0.82 d0.5", ["photograph", "biscuits", "cards"]),
    "island_s": ("d0.5 c0.6 c0.9 k0.7 d0.5 c0.8", ["thermometers", "marbles", "tubing", "spoons", "string", "tickets"]),
    "island_n": ("c0.7 d0.5 c0.8 c0.8 d0.5 c0.7", ["glass", "corks", "labels", "gloves", "pencils", "stamps"]),
}

sink = bench(BENCHES["sink"][0], hole=(.06, .05, .5, .4)) + tiles_behind(2.0) + [
    # The bowl, white enamel, and its drain
    b(.5, .012, .4, .06, .71, .05, ENAMEL), b(.012, .19, .4, -.184, .71, .05, ENAMEL), b(.012, .19, .4, .304, .71, .05, ENAMEL), b(.5, .19, .012, .06, .71, -.144, ENAMEL), b(.5, .19, .012, .06, .71, .244, ENAMEL),
    cyl(.05, .004, .06, .722, .05, STEEL), cyl(.03, .0045, .06, .722, .05, DARK),
    # A draining board with pegs, and things on them
    b(.86, .62, .022, .06, 1.42, -.337, BIRCH, .008), b(.86, .03, .07, .06, 1.4, -.31, BIRCH, .006),
    *[cyl(.012, .1, .06 + x, 1.55 + r * .17, -.28, BIRCH, turn=[64, 0, 0]) for r in range(3) for x in (-.33, -.2, -.07, .07, .2, .33)],
    *[q | {"turn": [118, 0, 0]} for x, y, m, n in ((-.33, 1.56, CONE, 1.1), (-.07, 1.55, ROUND, 1.2), (.2, 1.56, CONE, .9), (-.2, 1.73, BEAKER, 1.0), (.07, 1.72, CONE, 1.2), (.33, 1.73, ROUND, 1.0), (-.33, 1.9, ROUND, .9), (.2, 1.9, BEAKER, .9)) for q in vessel(m, .06 + x, y, -.235, n)],
    # Soap, a brush in a jar, a folded towel
    b(.09, .012, .06, -.36, .9, .02, ENAMEL, .005), b(.065, .024, .042, -.36, .911, .02, "#d8a44c r0.5", .009),
    *vessel(BEAKER, .5, .9, -.12, 1.1), *[cyl(.007, .2, .49 + i * .016, .91, -.12, BIRCH, turn=[4 - 7 * i, 0, 8 * i - 9]) for i in range(3)], *[cyl(.026, .06, .475 + i * .03, 1.09, -.118, "#e8e0cc r0.95", turn=[4 - 7 * i, 0, 8 * i - 9]) for i in range(3)],
    b(.24, .03, .16, .78, .9, .02, LINEN, .012), b(.24, .028, .16, .78, .93, .02, LINEN, .012), b(.03, .0605, .162, .72, .9, .02, COBALT, .004),
]


def shelf(w, things):
    """Two birch shelves on iron brackets. The origin is on the wall, at the lower shelf."""
    parts = []
    for level in (0, .4):
        parts += [b(w, .024, .24, 0, level - .024, .12, BIRCH, .006), b(w, .012, .01, 0, level + .03, .236, STEEL, .004)]
        for x in (-w / 2 + .15, w / 2 - .15):
            parts += [b(.02, .14, .012, x, level - .16, .006, IRON), b(.02, .012, .2, x, level - .036, .1, IRON), b(.016, .012, .2, x, level - .1, .075, IRON, None, [-38, 0, 0])]
    return parts + things


def row(w, level, seed, kinds="bbcbrbkb"):
    out, x, i = [], -w / 2 + .1, seed
    while x < w / 2 - .06:
        k, n = kinds[i % len(kinds)], .95 + .25 * ((i * 37) % 10) / 10
        z = .115 + .02 * ((i * 53) % 3 - 1)
        if k == "b":
            out += bottle(x, level, z, n * 1.15, [BLUE, AMBER, BLUE, "#e4ded0 r0.15", "#6a161c r0.12 a0.94"][(i * 7) % 5])
        elif k == "c":
            out += vessel(CONE, x, level, z, n * 1.2, fill=["#d8a838 r0.1", "#2c50c0 r0.1", "#c04a70 r0.1"][i % 3], up_to=.4)
        elif k == "r":
            out += [cyl(.075, .014, x, level, z, CORK)] + vessel(ROUND, x, level + .008, z, n * 1.2)
        else:
            out += vessel(BEAKER, x, level, z, n) + vessel(BEAKER, x, level + .085 * n, z, n * .86)
        x += .115 + .02 * ((i * 31) % 3)
        i += 1
    return out


# Tall things ----------------------------------------------------------------------
COPPER = "#b8744a r0.38 m0.6"
incubator = [
    hit(.86, 1.72, .6, 0, 0, 0), *[cyl(.05, .1, x, 0, z, STEEL) for x in (-.34, .34) for z in (-.22, .22)],
    b(.86, .64, .58, 0, .1, 0, ENAMEL, .03), b(.86, .2, .58, 0, 1.52, 0, ENAMEL, .03), *[b(.065, .86, .56, x, .7, -.01, ENAMEL, .012) for x in (-.397, .397)], b(.8, .86, .03, 0, .7, -.265, ENAMEL),
    # Copper inside, warm, with two shelves
    b(.74, .8, .01, 0, .73, -.24, COPPER), *[b(.01, .8, .5, x, .73, 0, COPPER) for x in (-.36, .36)], b(.74, .01, .5, 0, .735, 0, COPPER), b(.74, .01, .5, 0, 1.51, 0, COPPER),
    b(.72, .008, .26, 0, 1.146, .02, STEEL), b(.72, .008, .26, 0, .816, .02, STEEL),
    b(.6, .02, .03, 0, 1.488, .18, "#ffc070 r0.5 g1.6", .008),
    # Head: name plate, dial, pilot lamp. Foot: a grille.
    b(.13, .05, .012, 0, 1.587, .294, COBALT, .004), cyl(.09, .02, -.24, 1.602, .3, STEEL, turn=FLAT), cyl(.075, .022, -.24, 1.601, .302, "#f4ecd4 r0.5", turn=FLAT), b(.003, .034, .002, -.24, 1.61, .3135, OXBLOOD, None, [0, 0, -30]),
    sph(.028, .028, .02, .24, 1.6, .292, "#ff9040 r0.3 g2", 12), *[b(.5, .012, .012, 0, .24 + i * .035, .288, "#c8c0aa r0.4", .004) for i in range(9)],
    b(.4, .05, .3, .1, 1.72, 0, "#6a3a22 r0.6", .008), b(.36, .04, .26, .08, 1.77, .01, COBALT, .006, [0, 6, 0]), *vessel(CONE, -.28, 1.72, .05, 1.4, fill="#d8a838 r0.1"),
]
icebox = [
    hit(.8, 1.6, .64, 0, 0, -.01), *[b(.06, .1, .06, x, 0, z, STEEL, .01) for x in (-.33, .33) for z in (-.26, .24)],
    b(.8, .22, .62, 0, .08, -.01, ENAMEL, .03), *[b(.5, .012, .012, 0, .13 + i * .03, .299, "#c8c0aa r0.4", .004) for i in range(4)], b(.8, .14, .62, 0, 1.46, -.01, ENAMEL, .05), *[b(.06, 1.26, .6, x, .25, -.01, ENAMEL, .02) for x in (-.37, .37)], b(.76, 1.26, .04, 0, .25, -.3, ENAMEL),
    b(.7, 1.18, .01, 0, .29, -.275, "#f6f3ea r0.35"), *[b(.01, 1.18, .54, x, .29, -.01, "#f6f3ea r0.35") for x in (-.338, .338)], b(.68, .01, .54, 0, .295, -.01, "#f6f3ea r0.35"), b(.68, .01, .54, 0, 1.462, -.01, "#f6f3ea r0.35"),
    *[b(.67, .008, .46, 0, y, -.02, "#cfe0e4 r0.1 a0.5") for y in (.512, .812, 1.12)], *[b(.67, .012, .008, 0, y - .002, .21, STEEL, .003) for y in (.512, .812, 1.12)],
    b(.2, .1, .1, 0, 1.36, -.2, "#eef2f4 r0.3", .02), sph(.04, .04, .04, .24, 1.41, -.2, "#fff0d0 r0.3 g1.2", 10), b(.24, .06, .18, .1, .3, 0, "#dfe8ee r0.2 a0.6", .01),
    b(.34, .16, .26, -.1, 1.6, 0, "#b08a58 r0.9", .008), *vessel(JAR, .24, 1.6, .05, 1.2, fill="#c8501c r0.2", up_to=.8),
]
autoclave = [
    hit(.62, 1.3, .54, 0, 0, 0), *[tube([[x, .8, z * .6], [x * 1.08, .4, z * .9], [x * 1.12, .02, z]], .018, STEEL) for x in (-.24, .24) for z in (-.22, .22)], *[cyl(.06, .02, x * 1.12, 0, z, DARK) for x in (-.24, .24) for z in (-.22, .22)],
    lathe([[0, 0], [.25, 0], [.275, .03], [.28, .06], [.28, .5], [.292, .505], [.292, .54], [.255, .54], [.25, .5], [.25, .05], [0, .05]], 0, .73, 0, STEEL, 36, turn=FLAT),
    *[lathe([[.281, 0], [.288, .005], [.288, .035], [.281, .04]], 0, .98, z, BRASS, 36, turn=FLAT) for z in (-.14, .1)],
    b(.42, .008, .38, 0, .872, .04, STEEL, .003), b(.42, .34, .02, 0, .42, .25, ENAMEL, .008), b(.5, .03, .4, 0, .3, 0, ENAMEL, .01),
    cyl(.022, .16, 0, 1.27, .06, BRASS), cyl(.15, .03, 0, 1.435, .09, BRASS, turn=FLAT), cyl(.13, .032, 0, 1.434, .1015, "#f4ecd4 r0.5", turn=FLAT),
    *[b(.0025, .012, .001, .052 * math.sin(math.radians(a)), 1.444 + .052 * math.cos(math.radians(a)), .1185, "#2a2622 r0.8", None, [0, 0, -a]) for a in range(-120, 121, 30)],
    tube([[.12, .27, 0], [.12, .4, 0], [.16, .45, 0], [.2, .5, -.1], [.2, 1.4, -.24]], .014, "#b8744a r0.3 m0.8", 0, 1.0, 0, 8), lathe([[0, 0], [.02, 0], [.024, .02], [.012, .05], [0, .06]], -.12, 1.27, .02, BRASS),
    b(.36, .1, .26, 0, .33, 0, LINEN, .02), b(.36, .09, .26, 0, .43, 0, LINEN, .02), b(.06, .192, .262, .1, .33, 0, COBALT, .01),
]
JARS = [("SODIUM CHLORIDE", "#f0eee8 r0.9"), ("CLEAN SAND", "#d8b878 r0.95"), ("COPPER SULFATE", "#2860c0 r0.4"), ("SULFUR", "#e8d048 r0.9"), ("CORKS", CORK), ("AGAR", "#e4d2a8 r0.9"),
        ("COTTON", "#f8f8f4 r1"), ("DISTILLED WATER", "#c8dce8 r0.05"), ("CHARCOAL", "#242424 r1"), ("IODINE", "#5a2a14 r0.1"), ("GELATIN", "#e8c890 r0.5"), ("COBALT CHLORIDE", "#a02050 r0.5")]
jars, jar_words = [
    hit(1.1, 2.0, .36, 0, 0, 0), *[b(.03, 2.0, .34, x, 0, 0, BIRCH, .006) for x in (-.535, .535)], b(1.06, 1.94, .014, 0, .04, -.16, BIRCH), b(1.12, .035, .37, 0, 2.0, 0, BIRCH, .01), b(1.06, .08, .3, 0, 0, 0, DARK),
    *[b(1.05, .022, .32, 0, y, 0, BIRCH, .005) for y in (.08, .5, .86, 1.22, 1.6)],
    # Books and boxes below
    *[b(.05, .28 + .02 * (i % 3), .2, -.47 + i * .055, .522, .02, [COBALT, "#6a3a22 r0.6", OXBLOOD, CREAM, "#8a6a34 r0.6"][i % 5], .005) for i in range(9)], b(.4, .22, .26, .27, .522, 0, "#b08a58 r0.9", .008), b(.41, .03, .27, .27, .7, 0, "#d8c49a r0.6", .006),
    b(.44, .3, .28, -.26, .102, 0, "#b08a58 r0.9", .01), b(.44, .3, .28, .26, .102, 0, "#a07a48 r0.9", .01),
], []
for i, (label, inside) in enumerate(JARS):
    jx, jy = -.4 + (i % 4) * .267, 1.622 - .36 * (i // 4) - (.02 if i // 4 else 0)
    jars += vessel(JAR, jx, jy, .02, 1.7, fill=inside, up_to=.62, sides=14) + [cyl(.16, .018, jx, jy + .206, .02, CORK), cyl(.13, .014, jx, jy + .2, .02, CORK), b(.15, .042, .0015, jx, jy + .07, .1025, PAPER)]
    jar_words.append([label, jx, jy + .091, .1035, .0125 if len(label) < 14 else .0105])

# What stands about on the benches ---------------------------------------------------
def stand(x, z, high=.62):
    return [b(.13, .014, .2, x, 0, z + .05, IRON, .004), cyl(.011, high, x, .01, z, STEEL)]


def clamp(x, y, z, reach):
    return [cyl(.024, .024, x, y - .012, z, BRASS), cyl(.007, reach, x, y, z + reach / 2, STEEL, turn=[90, 0, 0]) | {"at": [x, y - reach / 2, z + reach / 2]}]


burettes = [
    *stand(0, -.06, .74), b(.3, .014, .02, 0, .56, -.045, STEEL, .004), *[cyl(.024, .03, x, .553, -.03, RUBBER) for x in (-.11, .11)],
    *[q for x, dye in ((-.11, "#b83a78 r0.1"), (.11, "#c8dce8 r0.05")) for q in (cyl(.018, .46, x, .27, -.03, GLASS), cyl(.0135, .3, x, .275, -.03, dye), cyl(.007, .08, x, .19, -.03, GLASS), cyl(.012, .034, x - .017, .245, -.03, BRASS, turn=[0, 0, 90]),
        *[b(.012, .0012, .001, x, .32 + i * .04, -.0205, PAPER) for i in range(9)])],
    *vessel(CONE, -.11, 0, -.03, 1.25, fill="#e8a8c0 r0.1", up_to=.35), *vessel(CONE, .11, 0, -.03, 1.25, fill="#c8dce8 r0.05", up_to=.45), b(.12, .003, .12, -.11, 0, -.03, ENAMEL), b(.12, .003, .12, .11, 0, -.03, ENAMEL),
]
drying = [
    # A slanted rack with test tubes and beakers upside down on its pegs, over a tray
    b(.42, .012, .2, 0, 0, 0, ENAMEL, .005), *[b(.42, .02, .01, 0, .004, z, ENAMEL, .004) for z in (-.095, .095)], *[b(.018, .3, .018, x, .01, -.07, BIRCH, .004) for x in (-.19, .19)], *[b(.4, .05, .016, 0, y, -.055, BIRCH, .004) for y in (.06, .15, .24)],
    *[cyl(.007, .07, -.16 + i * .064, y, -.02, BIRCH, turn=[66, 0, 0]) for y in (.065, .155, .245) for i in range(6)],
    *[q | {"turn": [156 - 180, 0, 0]} for y in (.045, .135) for i in range(6) if (i * 5 + int(y * 100)) % 4 for q in (cyl(.017, .11, -.16 + i * .064, y, .005, GLASS), sph(.017, .017, .017, -.16 + i * .064, y + .102, .005 - .02, GLASS, 8))],
    *vessel(BEAKER, -.1, .236, .0, .7), *vessel(BEAKER, .09, .236, .0, .7),
]
book = [
    # A handbook open on a sloping stand
    b(.34, .014, .24, 0, .055, 0, BIRCH, .004, [24, 0, 0]), b(.34, .024, .014, 0, .012, .112, BIRCH, .004), b(.03, .1, .012, 0, 0, -.095, BIRCH, .003),
    b(.31, .008, .215, 0, .067, .002, OXBLOOD, .003, [24, 0, 0]), *[b(.146, .016, .2, x, .073, .004, PAPER, .006, [24, 0, 0]) for x in (-.075, .075)],
    *[b(.11 if i % 5 else .06, .0008, .003, x, .0888 - (i - 4.5) * .0063, .0076 + (i - 4.5) * .0142, "#4a443c r0.9", None, [24, 0, 0]) for x in (-.075, .075) for i in range(10)],
]
cylinders = [q for i, (h, r, dye, up) in enumerate(((.34, .028, "#2a5ac0 r0.1", .5), (.27, .023, "#c8dce8 r0.05", .7), (.21, .019, "#d8a838 r0.1", .4), (.16, .015, "#3a9a5c r0.1", .6))) for q in (
    cyl(r * 3.1, .012, -.13 + i * .09, 0, .012 * (i % 2), GLASS), cyl(r * 2, h, -.13 + i * .09, .012, .012 * (i % 2), GLASS), cyl(r * 1.8, h * up, -.13 + i * .09, .014, .012 * (i % 2), dye), *[b(r * .8, .0012, .001, -.13 + i * .09, .012 + h * k / 10, r + .012 * (i % 2) + .0004, PAPER) for k in range(2, 10)])]
funnel = [
    *stand(0, -.07, .46), *clamp(0, .3, -.07, .07), lathe([[.045, 0], [.049, 0], [.049, .008], [.045, .008]], 0, .296, .045, STEEL, 24),
    lathe([[.006, 0], [.007, .07], [.066, .15], [.069, .15], [.012, .07], [.008, .0]][::1], 0, .22, .045, GLASS, 24), lathe([[0, 0], [.056, .066], [.053, .066], [0, .004]], 0, .3, .045, "#f4f0e4 r1", 24), *vessel(BEAKER, 0, 0, .045, 1.4, fill="#d8a838 r0.1", up_to=.4),
    *vessel(BOTTLE, .17, 0, .02, 1.3, AMBER), cyl(.034, .02, .17, .16, .02, CORK),
]
dishes = [
    b(.34, .01, .22, 0, 0, 0, ENAMEL, .005), *[b(.34, .018, .006, 0, .003, z, ENAMEL, .003) for z in (-.107, .107)], *[b(.006, .018, .22, x, .003, 0, ENAMEL, .003) for x in (-.167, .167)],
    *[q for sx, sz, n in ((-.1, -.04, 5), (.02, -.045, 3), (-.04, .055, 1)) for i in range(n) for q in (cyl(.096, .014, sx, .011 + i * .018, sz, GLASS), cyl(.088, .006, sx, .013 + i * .018, sz, ["#d8a858 r0.3", "#7a2a20 r0.3"][(i + n) % 2]))],
    # Wire loops in a holder
    b(.05, .03, .05, .11, .01, -.04, BIRCH, .005), *[cyl(.005, .16, .1 + i * .012, .035, -.04, BRASS, turn=[6 - 8 * i, 0, 7 - 9 * i]) for i in range(3)],
]
tubes = [
    b(.3, .012, .07, 0, 0, 0, BIRCH, .003), b(.3, .01, .07, 0, .07, 0, BIRCH, .003), *[b(.012, .085, .07, x, 0, 0, BIRCH, .003) for x in (-.147, .147)],
    *[q for i in range(7) if i != 4 for q in (cyl(.019, .12, -.12 + i * .04, .014, 0, GLASS), cyl(.0165, .03 + .012 * ((i * 3) % 4), -.12 + i * .04, .016, 0, ["#d8a838 r0.1", "#b83a48 r0.1", "#3a8a94 r0.1", "#c8dce8 r0.05"][i % 4]), cyl(.021, .014, -.12 + i * .04, .128, 0, "#f4f0e8 r1"))],
]

# Small things ---------------------------------------------------------------------
stool = [
    lathe([[0, 0], [.15, 0], [.17, .012], [.168, .03], [.14, .038], [0, .036]], 0, .58, 0, BIRCH, 28), hit(.32, .6, .32, 0, 0, 0), cyl(.045, .3, 0, .28, 0, STEEL), cyl(.2, .012, 0, .568, 0, STEEL),
    *[tube([[0, .32, 0], [.09 * math.sin(a), .2, .09 * math.cos(a)], [.2 * math.sin(a), .012, .2 * math.cos(a)]], .012, ENAMEL) for a in (math.radians(q) for q in (45, 135, 225, 315))],
    lathe([[.136, 0], [.146, 0], [.15, .008], [.146, .016], [.136, .016]], 0, .13, 0, STEEL, 28), *[cyl(.034, .012, .2 * math.sin(a), 0, .2 * math.cos(a), RUBBER) for a in (math.radians(q) for q in (45, 135, 225, 315))],
]
reagents = [
    *[b(.03, .42, .14, x, 0, 0, BIRCH, .006) for x in (-.92, 0, .92)], *[b(1.87, .018, .15, 0, y, 0, BIRCH, .005) for y in (.17, .4)], *[b(1.84, .01, .008, 0, y + .035, z, STEEL, .003) for y in (.17, .4) for z in (-.07, .07)],
    *[q for i in range(13) if i != 6 for q in bottle(-.84 + i * .14, .188, 0, 1.12, [BLUE, AMBER, "#e4ded0 r0.15"][(i * 5) % 3])],
    *[q for i in range(9) if i != 4 for q in bottle(-.8 + i * .2, .418, 0, 1.35, [BLUE, BLUE, "#6a161c r0.12 a0.94"][i % 3])],
    # Gas and water taps at each end
    *[q for x in (-1.12, 1.12) for q in (cyl(.06, .012, x, 0, 0, BRASS), cyl(.02, .16, x, 0, 0, BRASS), *[tube([[0, .15, 0], [0, .16, s * .03], [0, .15, s * .07], [0, .13, s * .085]], .007, BRASS, x) for s in (-1, 1)], b(.05, .012, .014, x, .165, 0, BRASS, .004))],
]
hutch = [
    # A cart with the pen on it
    hit(.94, .84, .54, 0, 0, 0), b(.92, .03, .52, 0, .6, 0, BIRCH, .008), b(.86, .02, .46, 0, .2, 0, BIRCH, .006), *[b(.035, .62, .035, x, .03, z, ENAMEL, .008) for x in (-.42, .42) for z in (-.22, .22)], *[sph(.055, .055, .055, x, 0, z, RUBBER, 12) for x in (-.42, .42) for z in (-.22, .22)],
    b(.86, .03, .46, 0, .632, 0, "#d8b45c r1", .008), *[b(.09 + .02 * (i % 3), .006, .008, -.36 + (i * .173) % .74, .66 + .002 * (i % 3), -.19 + (i * .117) % .38, ["#e4c474 r1", "#c89c44 r1"][i % 2], None, [0, i * 47, 4]) for i in range(34)],
    *[b(.92, .02, .02, 0, y, z, BIRCH, .005) for z in (-.25, .25) for y in (.63, .84)], *[b(.02, .02, .5, x, y, 0, BIRCH, .005) for x in (-.45, .45) for y in (.63, .84)],
    *[b(.004, .2, .004, -.44 + i * .044, .645, z, STEEL) for i in range(21) for z in (-.25, .25)], *[b(.004, .2, .004, x, .645, -.22 + i * .044, STEEL) for i in range(11) for x in (-.45, .45)],
    # A house with a chimney, a bowl, a water bottle, a small rug
    b(.2, .13, .2, -.32, .655, -.1, CREAM, .006), prism([[-.13, 0], [.13, 0], [0, .09]], .24, -.32, .785, -.1, OXBLOOD), b(.04, .07, .04, -.37, .83, -.14, "#8a4a34 r0.8"),
    b(.075, .075, .003, -.32, .657, .0015, "#1c120c r0.9"), cyl(.075, .003, -.32, .7305, .0015, "#1c120c r0.9", turn=FLAT) | {"at": [-.32, .7305, .0008]}, b(.045, .016, .002, -.32, .777, .002, PAPER),
    lathe([[0, 0], [.045, 0], [.055, .03], [.048, .03], [.04, .008], [0, .008]], .33, .66, .12, COBALT), *[sph(.014, .01, .012, .33 + .02 * math.sin(i * 2), .668, .12 + .02 * math.cos(i * 2), "#8a6a34 r0.9", 6) for i in range(7)],
    *vessel(BOTTLE, .4, .74, -.16, 1.2, fill="#bcd8e8 r0.05", up_to=.6), b(.2, .006, .14, .1, .659, -.1, COBALT, .002), b(.2, .0065, .02, .1, .659, -.1, CREAM, .002),
    # His plate, and hay below
    b(.34, .07, .008, 0, .535, .262, COBALT, .003), b(.5, .16, .3, -.1, .22, 0, "#d8b45c r1", .04), b(.24, .14, .26, .27, .22, 0, "#b08a58 r0.9", .008),
]
desk_things = [
    # A blotter, a cup of pencils, books against the wall, a framed certificate
    b(.52, .005, .36, -.2, .9, .1, "#1c2a5c r0.9", .002), *vessel(BEAKER, .12, .9, -.16, .9, BLUE), *[cyl(.007, .15, .105 + i * .015, .905, -.16, ["#d8a020 r0.5", OXBLOOD, "#d8a020 r0.5"][i], turn=[5 - 6 * i, 0, 9 * i - 9]) for i in range(3)],
    *[b(.036 + .008 * (i % 2), .22 + .02 * (i % 3), .16, -.6 + i * .044, .9, -.17, [OXBLOOD, "#6a5a34 r0.6", COBALT, CREAM][i % 4], .004) for i in range(5)],
    lathe([[0, 0], [.03, 0], [.038, .06], [.038, .07], [.034, .07], [.028, .008], [0, .008]], .12, .9, .16, ENAMEL), cyl(.066, .002, .12, .955, .16, "#5a2c14 r0.1"),
]
lamp = [cyl(.15, .016, 0, 0, 0, COBALT), tube([[0, .01, 0], [0, .24, 0], [.02, .36, .01], [.06, .4, .035], [.1, .385, .06]], .007, BRASS), lathe([[0, .1], [.024, .1], [.03, .08], [.084, 0], [.08, 0], [.026, .07], [0, .075]], .1, .305, .06, COBALT, 28)]
gooseneck = [cyl(.13, .02, 0, 0, 0, ENAMEL), tube([[0, .01, 0], [0, .26, -.02], [.05, .4, 0], [.16, .44, .05], [.25, .4, .09]], .008, STEEL), lathe([[0, .09], [.02, .09], [.03, .07], [.075, 0], [.07, 0], [.025, .06], [0, .065]], .25, .315, .09, ENAMEL, 24), sph(.06, .05, .06, .25, .312, .09, OPAL, 12)]
chair = [
    # The cardiogram's chair: buttoned leather on a birch frame
    hit(.7, 1.2, .1, 0, 0, -.33), hit(.62, .46, .6, 0, 0, 0), *[hit(.08, .66, .5, x, 0, .02) for x in (-.31, .31)],
    b(.54, .12, .56, 0, .37, .02, LEATHER, .05), b(.54, .66, .12, 0, .46, -.28, LEATHER, .05, [-7, 0, 0]), b(.4, .2, .1, 0, 1.08, -.36, LEATHER, .045, [-4, 0, 0]),
    *[sph(.022, .022, .014, x, y, -.208 - (y - .6) * .12, "#2c0c0a r0.4", 8) for x in (-.15, 0, .15) for y in (.66, .82, .98)],
    *[b(.075, .04, .5, x, .628, .02, BIRCH, .014) for x in (-.295, .295)], *[b(.05, .63, .05, x, 0, z, BIRCH, .01) for x in (-.295, .295) for z in (-.24, .24)], b(.6, .06, .5, 0, .3, 0, BIRCH, .01), b(.46, .03, .24, 0, .09, .4, BIRCH, .008), *[b(.03, .09, .2, x, 0, .4, BIRCH, .006) for x in (-.18, .18)], b(.4, .008, .18, 0, .12, .4, RUBBER, .003),
]
blackboard = [b(1.74, 1.02, .02, 0, -.51, .006, "#1d2423 r0.75"), *[b(1.82, .05, .035, 0, y, .016, BIRCH, .008) for y in (-.55, .5)], *[b(.05, 1.02, .035, x, -.51, .016, BIRCH, .008) for x in (-.885, .885)], b(1.7, .02, .08, 0, -.565, .05, BIRCH, .006),
              *[cyl(.012, .07, -.5 + i * .16, -.545, .06, ["#ece8dc r0.95", "#f0dc88 r0.95", "#a8c0f0 r0.95"][i], turn=[0, 20 * i, 90]) for i in range(3)], b(.14, .04, .05, .4, -.545, .055, BIRCH, .008), b(.14, .014, .05, .4, -.55, .055, "#5a5650 r1", .004)]
rug = [b(1.5, .012, .8, 0, 0, 0, "#17307f r0.95", .005), *[b(1.5, .0125, .03, 0, 0, z, CREAM, .005) for z in (-.32, .32)]]

KINDS = {
    **{f"hospital_lab_bench_{k}": prop(bench(v[0], back=not k.startswith("island"), d=.6 if k.startswith("island") else (.62 if k == "desk" else .7), top=BIRCH if k == "desk" else SLATE) + (tiles_behind(sum(float(q[1:]) for q in v[0].split())) if k in ("cabbage", "still", "microscope", "blood") else []), script="hospital/lab_bench", lods=True) for k, v in BENCHES.items() if k != "sink"},
    "hospital_lab_bench_sink": prop(sink, script="hospital/lab_bench", lods=True),
    "hospital_lab_tap": prop([], script="tap"),
    **{f"hospital_lab_{k}": prop(v, lods=True, merge=True) for k, v in dict(burettes=burettes, drying=drying, book=book, cylinders=cylinders, funnel=funnel, dishes=dishes, tubes=tubes).items()},
    "hospital_lab_shelf_a": prop(shelf(1.9, row(1.9, 0, 1) + row(1.9, .4, 5, "bbkbcbrb")), lods=True), "hospital_lab_shelf_b": prop(shelf(1.9, row(1.9, 0, 11, "bcbbrbbk") + row(1.9, .4, 17)), lods=True),
    "hospital_lab_blood": prop([], script="hospital/lab_blood"), "hospital_lab_microscope": prop([], script="hospital/lab_microscope"), "hospital_lab_cabbage": prop([], script="hospital/lab_cabbage"),
    "hospital_lab_still": prop([], script="hospital/lab_still"), "hospital_lab_centrifuge": prop([], script="hospital/lab_centrifuge"), "hospital_lab_chroma": prop([], script="hospital/lab_chroma"), "hospital_lab_balance": prop([], script="hospital/lab_balance"),
    "hospital_lab_heart": prop(chair, script="hospital/lab_heart"), "hospital_lab_incubator": prop(incubator, script="hospital/lab_incubator"), "hospital_lab_icebox": prop(icebox, script="hospital/lab_icebox"), "hospital_lab_autoclave": prop(autoclave, script="hospital/lab_autoclave"),
    "hospital_lab_jars": prop(jars, script="hospital/lab_words", lods=True), "hospital_lab_reagents": prop(reagents, lods=True), "hospital_lab_hutch": prop(hutch, script="hospital/lab_guinea_pig"),
    "hospital_lab_blackboard": prop(blackboard, script="hospital/lab_blackboard"), "hospital_lab_recorder": prop([], script="hospital/lab_recorder"), "hospital_lab_desk_things": prop(desk_things), "hospital_lab_lamp": prop(lamp, script="hospital/lab_lamp", merge=True),
    "hospital_lab_gooseneck": prop(gooseneck, merge=True), "hospital_lab_globe": prop(globe(0, H, 0, .62, .38), merge=True), "hospital_lab_stool": prop(stool, seats=[seat(0, .62, 0, w=.42, d=.42)]), "hospital_lab_rug": prop(rug, merge=True), "hospital_lab_words": prop([], script="hospital/lab_words"),
}


def bench_at(name, x, z, yaw=0):
    return P(f"lab_bench_{name}", f"hospital_lab_bench_{name}", x, z, yaw, bays=BENCHES[name][0], holds=BENCHES[name][1])


N, E, S, W = -8.55, 19.54, -2.6, 8.1  # Where things along each wall stand, or the wall itself.
IX, IZ = 14.2, -5.85
PROPS = [
    # North
    bench_at("sink", 9.4, N), P("lab_tap", "hospital_lab_tap", 9.46, N), bench_at("cabbage", 11.52, N), P("lab_cabbage", "hospital_lab_cabbage", 11.52, N, y=.9), bench_at("still", 13.74, N), P("lab_still", "hospital_lab_still", 13.74, N, y=.9),
    P("lab_shelf_a", "hospital_lab_shelf_a", 11.52, -8.9, y=1.62), P("lab_shelf_b", "hospital_lab_shelf_b", 13.74, -8.9, y=1.72),
    P("lab_incubator", "hospital_lab_incubator", 15.4, -8.58), P("lab_autoclave", "hospital_lab_autoclave", 16.4, -8.58), P("lab_icebox", "hospital_lab_icebox", 17.36, -8.56), P("lab_jars", "hospital_lab_jars", 18.5, -8.7, lines=jar_words),
    # East, under the windows
    bench_at("microscope", E, -7.2, -90), P("lab_microscope", "hospital_lab_microscope", E - .05, -7.2, -90, y=.9), bench_at("blood", E, -4.4, -90), P("lab_blood", "hospital_lab_blood", E - .05, -4.4, -90, y=.9), P("lab_gooseneck", "hospital_lab_gooseneck", E + .1, -5.05, -90, y=.9),
    # South
    P("lab_pym", "hospital_lab_hutch", 12.75, -2.9, 180), bench_at("desk", 14.4, -2.87, 180), P("lab_desk_things", "hospital_lab_desk_things", 14.4, -2.87, 180), P("lab_recorder", "hospital_lab_recorder", 13.98, -2.88, 180, y=.9), P("lab_lamp", "hospital_lab_lamp", 14.9, -2.8, 180, y=.9),
    P("lab_notebook", "document", 14.6, -3.04, 176, y=.908, text="hospital_lab/notebook"), P("lab_heart", "hospital_lab_heart", 17.35, -3.24, 180),
    # The island
    bench_at("island_s", IX, IZ + .25), bench_at("island_n", IX, IZ - .25, 180), P("lab_reagents", "hospital_lab_reagents", IX + .02, IZ, y=.9), P("lab_centrifuge", "hospital_lab_centrifuge", 12.66, IZ + .22, y=.9), P("lab_balance", "hospital_lab_balance", 15.72, IZ + .25, y=.9), P("lab_chroma", "hospital_lab_chroma", 14.7, IZ - .32, 180, y=.9),
    P("lab_rules", "document", 14.2, IZ + .4, 6, y=.901, text="hospital_lab/please"),
    # On the benches
    *[P(f"lab_{id}", f"hospital_lab_{kind}", x, z, yaw, y=.9) for id, kind, x, z, yaw in (
        ("cylinders", "cylinders", 10.74, N - .1, 0), ("tubes_a", "tubes", 12.3, N - .02, 0), ("dishes", "dishes", 12.97, N, 0), ("funnel", "funnel", 14.4, N - .05, 0), ("book_a", "book", 14.42 + .28, N + .2, -12),
        ("drying", "drying", 13.62, IZ + .32, 0), ("burettes", "burettes", 15.02, IZ + .32, 0), ("tubes_b", "tubes", 13.2, IZ - .32, 180), ("cylinders_b", "cylinders", 15.75, IZ - .3, 180), ("book_b", "book", 13.72, IZ - .33, 176),
        ("tubes_c", "tubes", E + .05, -6.38, -90), ("funnel_b", "funnel", E + .1, -3.55, -90), ("dishes_b", "dishes", E, -8.02, -90))],
    # West
    P("lab_blackboard", "hospital_lab_blackboard", W, -4.62, 90, y=1.55), P("lab_clock", "hospital_clock", W, -4.62, 90, y=2.62), P("lab_sign_passage", "hospital_sign", W, -7, 90, y=2.42, text="PASSAGE"), P("lab_sign_consulting", "hospital_sign", 10.2, S, 180, y=2.42, text="CONSULTING"),
    P("lab_speaker", "hospital_speaker", 15.6, S, 180, y=2.9), P("lab_hutch_words", "hospital_lab_words", 12.75, -2.9, 180, lines=[["DR. PYM", 0, .576, .2675, .026, "sign", "#ece9de"], ["Guinea pig", 0, .5505, .2675, .015, "hand", "#ece9de"]]),
    P("lab_pym_card", "document", 13.42, S - .005, 180, y=1.4, text="hospital_lab/pym", standing=True),
    # Stools, globes
    P("lab_stool_1", "hospital_lab_stool", 18.82, -7.05), P("lab_stool_2", "hospital_lab_stool", 18.82, -4.75), P("lab_stool_3", "hospital_lab_stool", 12.35, -7.95), P("lab_stool_4", "hospital_lab_stool", 14.55, -3.68), P("lab_stool_5", "hospital_lab_stool", 14.95, -4.98), P("lab_rug", "hospital_lab_rug", 14.5, -3.75, y=0),
    *[P(f"lab_globe_{i + 1}", "hospital_lab_globe", x, z) for i, (x, z) in enumerate(((10.2, -5.8), (13.0, -7.2), (15.6, -4.6), (18.0, -6.0)))],
]
LIGHTS = [
    Lt("lab_globe_a", 10.2, -5.8, 2.6, (.38, .38), 1.7, 7.5, WARM, panel=False), Lt("lab_globe_b", 13.0, -7.2, 2.6, (.38, .38), 1.6, 7, WARM, panel=False), Lt("lab_globe_c", 15.6, -4.6, 2.6, (.38, .38), 1.7, 7, WARM, panel=False), Lt("lab_globe_d", 18.0, -6.0, 2.6, (.38, .38), 1.6, 7, WARM, panel=False),
    Lt("lab_blood_light", E - .02, -4.8, 1.2, (.08, .08), .5, 2.2, WARM, panel=False), Lt("lab_warm_shelf", 15.4, -8.2, 1.45, (.5, .05), .35, 1.6, "#ffb060", panel=False),
]


def using(name, node, *call, **more):
    return view(name, 14, -5, 0, station=f"Generated/Props/{node}/Station", use=True, **({"call": list(call)} if call else {}), **more)


VIEWS = [
    view("lab_from_south", 10.2, -3.1, -35, -8), view("lab_north", 13.4, -4.6, 0, -8), view("lab_east", 16.4, -5.9, -90, -10), view("lab_south", 15.2, -6.9, 180, -14), view("lab_island", 14.2, -3.9, 0, -28),
    view("lab_near_heart", 16.3, -5.2, 205, -8), view("lab_near_still", 13.74, -7.3, 0, -20), view("lab_near_island_n", 14.6, -7.45, 180, -26), view("lab_near_sink", 9.4, -7.3, 0, -24),
    using("lab_use_blood", "LabBlood"), using("lab_use_incubator", "LabIncubator"), using("lab_use_microscope", "LabMicroscope", "set_out", 2, 0, 1), using("lab_use_heart", "LabHeart", "start"),
]
