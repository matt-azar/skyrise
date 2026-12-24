"""The children's ward of Hale Memorial: a clinic for toys, the plaster corner, play
things, and the newborn nursery behind glass. See docs/hospital.md.

The room is 16 by 6 m, [4, -15] to [20, -9]. The way in is at x 6 on the south side. Toys
are modeled by tools/hospital/children_toys.py and pictures by tools/hospital/children_art.py.
"""
from hospital_kit import *

QUILT, WHITE = "#1f3f94 r0.95", "#f1ecdf r0.95"
CANE = "#b98a52 r0.7"
S = "hospital/children_"


def bar(points, r=.009, mat=ENAMEL, sides=8):
    return tube(points, r, mat, sides=sides)


def end(x, z, w, y0, y1, bars=5, r=.008):
    """A bedstead's end: a bent tube with thinner bars in it, from y0 to y1."""
    h = w / 2
    bend = min(.07, (y1 - y0) * .4)
    frame = [[x - h, y0, z], [x - h, y1 - bend, z], [x - h + bend * .3, y1 - bend * .3, z], [x - h + bend, y1, z], [x + h - bend, y1, z], [x + h - bend * .3, y1 - bend * .3, z], [x + h, y1 - bend, z], [x + h, y0, z]]
    low = y0 + (y1 - y0) * .42
    out = [bar(frame, r), bar([[x - h, low, z], [x + h, low, z]], r * .7, sides=6)]
    for i in range(bars):
        at = x - h + w * (i + 1) / (bars + 1)
        out.append(bar([[at, low, z], [at, y1, z]], r * .5, sides=5))
    return out + [sph(r * 3.4, r * 3.4, r * 3.4, x + side * h, y1 - bend - r, z, BRASS, sides=8) for side in (-1, 1)]


def toy_beds():
    """The bench and its eight bedsteads. Places match children_beds.gd."""
    W, D, T = 5.36, .82, .46
    out = [s(W, T - .1, D - .06, 0, .1, -.01, BIRCH), s(W + .04, .035, D, 0, T - .005, 0, BIRCH), b(W, .1, D - .14, 0, 0, -.02, "#17307f r0.4"),
           b(W + .042, .012, .004, 0, T + .006, D / 2, COBALT)]
    for i in range(6):
        x = -W / 2 + W * (i + .5) / 6
        out += [b(W / 6 - .05, T - .18, .018, x, .13, D / 2 - .034, "#d9a866 r0.4", r=.006)]
        out += [tube([[x + side * .05, .33, D / 2 - .02], [x + side * .05, .33, D / 2 + .012]], .006, STEEL) for side in (-1, 1)]
        out += [tube([[x - .06, .33, D / 2 + .012], [x + .06, .33, D / 2 + .012]], .007, STEEL)]
    for i, x in enumerate((-2.27, -1.67, -1.07, -.47, .13, .73, 1.33, 2.13)):
        w = .44 if i < 7 else .98
        out += end(x, -.345, w, T + .03, T + .47, 5 if i < 7 else 11) + end(x, .335, w, T + .03, T + .22 + .06, 5 if i < 7 else 11)
        for side in (-1, 1):
            out += [bar([[x + side * w / 2, T + .1, -.345], [x + side * w / 2, T + .1, .335]], .007, sides=6)]
        out += [b(w - .02, .07, .67, x, T + .135, -.005, WHITE, r=.03), b(w * .74 if i < 7 else .3, .06, .16, x if i < 7 else x - .32, T + .19, -.25, "#f8f5ea r0.95", r=.028),
                b(.075, .075, .006, x, T + .443, -.338, "#f3ecd8 r0.3", r=.003)]
        out += [b(.13, .17, .004, x, T + .078, .347, STEEL, r=.002)]
    return out


def table():
    """The treatment table, with the waiting bench behind it. See children_clinic.gd."""
    T = .83
    out = [s(1.98, .04, .68, 0, T - .04, 0, ENAMEL, r=.016), b(1.984, .008, .684, 0, T - .036, 0, COBALT), b(1.2, .014, .6, 0, T, .01, "#f4f0e4 r0.95", r=.006),
           b(1.202, .0025, .03, 0, T + .0132, .25, "#1f3f94 r0.95"), b(1.202, .0025, .03, 0, T + .0132, -.23, "#1f3f94 r0.95"),
           s(1.8, .03, .54, 0, .22, 0, ENAMEL, r=.012), b(1.9, .07, .6, 0, T - .11, 0, ENAMEL, r=.01)]
    for x in (-.93, .93):
        for z in (-.28, .28):
            out += [tube([[x, .05, z], [x, T - .04, z]], .017, STEEL), sph(.06, .06, .06, x, 0, z, RUBBER, sides=10)]
    # Under it: folded blankets, a basket of odd parts and a box of buttons.
    for i in range(5):
        out.append(b(.42, .035, .32, -.55, .25 + i * .036, 0, [WHITE, QUILT, WHITE, "#7a221a r0.95", WHITE][i], r=.015))
    out += [lathe([[0, 0], [.14, 0], [.17, .08], [.175, .17], [.16, .17], [.15, .05], [0, .03]], 0, .25, 0, CANE)]
    for i in range(7):
        a = i * 2.4
        out.append(sph(.075, .07, .075, .08 * math.cos(a), .36 + .012 * (i % 3), .08 * math.sin(a), ["#a8682c r0.95", "#d9c3a6 r0.95", "#7d8aa6 r0.95", "#e6b84a r0.9"][i % 4], sides=10))
    out += [b(.36, .16, .24, .56, .25, .02, "#7a221a r0.6", r=.01), b(.37, .03, .25, .56, .41, .02, "#8c2f22 r0.6", r=.01), b(.16, .05, .003, .56, .31, .143, PAPER)]
    # The bench where they wait, and Otto's shelf over it.
    z = -.53
    out += [s(2.04, .035, .3, 0, .84, z + .01, BIRCH), s(2.04, .52, .03, 0, .855, z - .15, BIRCH), s(1.0, .03, .22, .05, 1.345, z - .06, BIRCH), b(1.004, .008, .004, .05, 1.352, z + .051, COBALT)]
    out += [b(.34, .085, .008, -.76, 1.262, z - .131, COBALT, r=.004)]
    for x in (-.98, .98):
        out += [s(.045, .84, .045, x, 0, z - .11, BIRCH), s(.045, .84, .045, x, 0, z + .1, BIRCH), b(.035, .16, .3, x, .87, z + .01, BIRCH, r=.012)]
    out += [b(1.9, .06, .03, 0, .3, z - .11, BIRCH)]
    for x in (-.42, .52):
        out += [prism([[0, 0], [.16, 0], [0, -.14]], .022, x, 1.345, z - .05, BIRCH, turn=[0, 90, 0])]
    # Instruments, cotton, and the baby alarm the nurse listens through.
    out += [b(.24, .012, .15, .78, T, .12, STEEL, r=.005)]
    for i, long in enumerate((.17, .15, .16)):
        out.append(tube([[.78 - long / 2, T + .017, .08 + i * .035], [.78 + long / 2, T + .017, .085 + i * .035]], .0035, "#d5d8da r0.18 m0.9", sides=6))
    out += [lathe([[0, 0], [.042, 0], [.045, .01], [.045, .09], [.04, .1], [0, .1]], -.52, T, .17, "glass"), sph(.07, .075, .07, -.52, T + .005, .17, "#faf7ee r1", sides=12), lathe([[0, 0], [.047, 0], [.047, .012], [.014, .02], [.012, .034], [0, .036]], -.52, T + .1, .17, STEEL)]
    out += [b(.24, .19, .13, -.8, T, -.14, "#6a3a1c r0.35", r=.022), cyl(.15, .012, -.8, T + .099, -.075, "#b58a3e r0.5 m0.3", turn=FLAT), cyl(.026, .02, -.72, T + .025, -.07, CREAM, turn=FLAT), cyl(.018, .014, -.88, T + .028, -.072, "#ff9a3a r0.3 g1.5", turn=FLAT)]
    for i in range(4):
        out.append(b(.13, .005, .004, -.8, T + .068 + i * .021, -.067, "#3a2210 r0.6"))
    out += [b(.27, .2, .004, .8, T + .035, -.148, PAPER, turn=[-11.5, 0, 0]), b(.29, .02, .07, .8, T, -.125, BIRCH, r=.006)]
    # A lamp on a bent neck, from the bench.
    out += [cyl(.09, .02, .96, .87, z + .02, COBALT), tube([[.96, .88, z + .02], [.98, 1.3, z], [.95, 1.62, z + .04], [.8, 1.76, z + .14], [.62, 1.76, z + .26]], .008, STEEL)]
    out += [lathe([[.03, .1], [.045, .09], [.13, 0], [.137, 0], [.137, .006], [.05, .1], [.03, .11]], .58, 1.66, z + .29, COBALT, turn=[-24, 0, 10]), sph(.085, .085, .085, .575, 1.665, z + .285, "#fff0d0 r0.3 g2.2", sides=14)]
    return out


def plaster_bench():
    """The plaster corner. Heights match children_plaster.gd."""
    T, W, D = .86, 1.7, .62
    out = [s(W, .035, D, 0, T - .035, 0, ENAMEL, r=.012), s(W - .06, .62, D - .08, 0, .12, -.03, BIRCH), b(W - .1, .12, D - .14, 0, 0, -.05, "#17307f r0.4"), b(W + .003, .008, D + .003, 0, T - .03, 0, COBALT)]
    for i in range(3):
        x = (i - 1) * .54
        out += [b(.5, .56, .018, x, .15, D / 2 - .07, "#d9a866 r0.4", r=.006), sph(.03, .03, .03, x + .2, .44, D / 2 - .05, STEEL, sides=10)]
    # The basin, sunk in the top.
    out += [lathe([[0, -.1], [.1, -.1], [.155, -.05], [.17, .004], [.185, .008], [.185, 0], [.16, -.06], [.1, -.11], [0, -.11]], -.58, T, 0, "#f6f3ea r0.12"), cyl(.32, .006, -.58, T - .001, 0, "#d9d4c6 r0.3"), cyl(.04, .004, -.58, T + .005, 0, STEEL)]
    # A bowl of water, rests for two arms, rolls of bandage and a jar of pens.
    out += [lathe([[0, .002], [.06, .002], [.09, .05], [.098, .075], [.104, .075], [.096, .045], [.065, 0], [0, 0]], .21, T, -.12, ENAMEL), cyl(.17, .004, .21, T + .05, -.12, "#dfe6e2 r0.05 a0.8")]
    for x in (-.08, .5):
        out += [b(.17, .05, .54, x, T, .02, BIRCH, r=.014), b(.14, .018, .5, x, T + .038, .02, "#17307f r0.95", r=.009)]
        out += [b(.012, .035, .07, x + side * .072, T + .045, .22, LEATHER, r=.005) for side in (-1, 1)]
    out += [s(1.0, .03, .16, .3, T + .3, -.22, BIRCH), b(.02, .3, .14, -.16, T, -.22, BIRCH), b(.02, .3, .14, .76, T, -.22, BIRCH)]
    for i in range(6):
        out.append(cyl(.075, .07, -.1 + i * .09, T + .33, -.22, "#efe9da r0.95"))
        out.append(cyl(.02, .072, -.1 + i * .09, T + .33, -.22, "#c9b48a r0.9"))
    for i in range(4):
        out.append(cyl(.075, .07, -.055 + i * .09, T + .4, -.22, "#efe9da r0.95"))
    out += [lathe([[0, 0], [.035, 0], [.037, .09], [.033, .09], [.031, .01], [0, .01]], .68, T + .33, -.2, COBALT)]
    for i, c in enumerate(("#22459c", "#8c2f22", "#2a2320", "#4f7a3a")):
        a = i * 1.6
        out.append(tube([[.68 + .012 * math.cos(a), T + .34, -.2 + .012 * math.sin(a)], [.68 + .034 * math.cos(a), T + .485, -.2 + .034 * math.sin(a)]], .005, c + " r0.3", sides=6))
    return out


def child_bed(tone):
    """A bed for somebody about five, its head at -Z."""
    out = end(0, -.68, .78, 0, .92, 7, .013) + end(0, .68, .78, 0, .66, 7, .013)
    out += [bar([[x, .33, -.68], [x, .33, .68]], .014) for x in (-.39, .39)]
    out += [b(.76, .15, 1.32, 0, .33, 0, WHITE, r=.05), b(.79, .09, .98, 0, .42, .17, tone, r=.045), b(.795, .1, .12, 0, .416, -.26, "#f8f5ea r0.95", r=.045), b(.54, .11, .3, 0, .47, -.47, "#f8f5ea r0.95", r=.05)]
    out += [b(.797, .006, .05, 0, .507, z, CREAM if tone == QUILT else QUILT) for z in (.36, .47)]
    return out + [hit(.8, .5, 1.38, 0, 0, 0)]


def partition(long, panes):
    """Birch and enamel to 0.9 m, glass above, its length along X."""
    out = [s(long, .82, .07, 0, .08, 0, BIRCH), b(long + .002, .08, .05, 0, 0, 0, "#17307f r0.4"), s(long, .045, .13, 0, .9, 0, ENAMEL, r=.012), b(long, .012, .074, 0, .84, 0, COBALT), s(long, .06, .07, 0, 2.18, 0, BIRCH)]
    for i in range(panes + 1):
        x = -long / 2 + .03 + (long - .06) * i / panes
        out.append(s(.055, 1.26, .065, x, .93, 0, BIRCH))
    out.append(s(long - .06, 1.24, .012, 0, .94, 0, GLASS))
    return out


def shelf():
    """A low bookcase with a slanted top to read at."""
    out = [s(1.1, .04, .34, 0, 0, 0, BIRCH), s(1.1, .03, .34, 0, .82, 0, BIRCH, r=.008), b(1.06, .8, .015, 0, .03, -.16, "#d9a866 r0.5"), b(1.06, .024, .31, 0, .41, 0, BIRCH), hit(1.1, .84, .34, 0, 0, 0)]
    out += [b(.03, .8, .34, x, .03, 0, BIRCH) for x in (-.535, .535)]
    rng = [3, 7, 4, 6, 5, 8, 3, 6, 4, 7, 5, 6]
    for row, y in enumerate((.04, .434)):
        x = -.5
        k = row * 5
        while x < .36:
            w = .018 + .006 * (rng[k % 12] % 4)
            tall = .2 + .012 * rng[(k + 3) % 12]
            out.append(b(w, tall, .2, x + w / 2, y, -.02, ["#7a261c r0.7", "#22459c r0.7", "#e0c080 r0.7", "#6a3a1c r0.7", "#dcd4c0 r0.7", "#3a4a6e r0.7"][(k * 5 + row) % 6], r=.002))
            x += w + .002
            k += 1
        out.append(b(.02, .23, .2, x + .05, y, -.02, "#22459c r0.7", turn=[0, 0, 14]))
    return out


def rug(rings):
    return [cyl(2 * r, .006 + i * .0012, 0, 0, 0, m) for i, (r, m) in enumerate(rings)]


KINDS = {
    "hospital_children_beds": prop(toy_beds(), script=S + "beds", lods=True),
    "hospital_children_table": prop(table(), script=S + "clinic", lods=True),
    "hospital_children_plaster_bench": prop(plaster_bench(), script=S + "plaster", lods=True),
    "hospital_children_tap": prop([], script="tap"),
    "hospital_children_bed_blue": prop(child_bed(QUILT), lods=True, seats=[seat(.2, .52, .05, 90, .9, .7)]),
    "hospital_children_bed_red": prop(child_bed("#7a221a r0.95"), lods=True, seats=[seat(.2, .52, .05, 90, .9, .7)]),
    "hospital_children_partition": prop(partition(4.25, 4)),
    "hospital_children_bassinet": prop([
        *[bar([[x, .05, z], [x * .92, .5, z * .96], [x, .93, z * .9]], .011, STEEL) for x in (-.262, .262) for z in (-.33, .33)],
        *[bar([[x, .93, -.3], [x, .93, .3]], .011, STEEL) for x in (-.262, .262)], *[bar([[-.255, .3, z], [.255, .3, z]], .009, STEEL) for z in (-.32, .32)],
        b(.5, .016, .62, 0, .3, 0, ENAMEL, r=.007), b(.34, .05, .26, 0, .318, -.1, QUILT, r=.02), b(.34, .05, .26, 0, .366, -.1, WHITE, r=.02),
        *[sph(.05, .05, .05, x, 0, z, RUBBER, sides=8) for x in (-.262, .262) for z in (-.33, .33)], hit(.56, .9, .8, 0, 0, 0)], script=S + "bassinet", lods=True),
    "hospital_children_scale": prop([], script=S + "scale"),
    "hospital_children_cabinet": prop([
        s(1.5, .74, .46, 0, .08, 0, ENAMEL, r=.012), b(1.44, .08, .4, 0, 0, 0, "#17307f r0.4"), s(1.54, .03, .5, 0, .82, 0, BIRCH, r=.01), b(1.544, .006, .504, 0, .826, 0, COBALT),
        *[q for i in range(3) for q in (b(.46, .66, .012, (i - 1) * .49, .12, .232, "#f3f0e6 r0.2", r=.005), tube([[(i - 1) * .49 + .16, .42, .24], [(i - 1) * .49 + .16, .42, .26], [(i - 1) * .49 + .16, .56, .26], [(i - 1) * .49 + .16, .56, .24]], .006, STEEL))],
        b(.2, .035, .28, -.6, .85, -.04, WHITE, r=.014), b(.2, .035, .28, -.6, .886, -.04, QUILT, r=.014), b(.2, .035, .28, -.6, .922, -.04, WHITE, r=.014),
        lathe([[0, 0], [.035, 0], [.036, .1], [.02, .12], [.02, .135], [0, .135]], .58, .85, -.08, COBALT_GLASS), lathe([[0, 0], [.03, 0], [.03, .07], [.018, .085], [.018, .1], [0, .1]], .67, .85, -.04, "#f3ecd8 r0.3")], lods=True),
    "hospital_children_rocker": prop([hit(.56, .42, .56, 0, 0, 0)], script=S + "rocker"),
    "hospital_children_mobile": prop([], script=S + "mobile"),
    "hospital_children_night_light": prop([], script=S + "night_light"),
    "hospital_children_stand": prop([cyl(.44, .025, 0, .68, 0, BIRCH, solid=True), cyl(.45, .008, 0, .686, 0, COBALT), tube([[0, .04, 0], [0, .68, 0]], .02, BIRCH), *[tube([[0, .12, 0], [.2 * math.cos(a), .02, .2 * math.sin(a)]], .015, BIRCH) for a in (.5, 2.6, 4.7)], hit(.3, .68, .3, 0, 0, 0)]),
    "hospital_children_crib": prop([
        *[q for x in (-.62, .62) for q in ([bar([[x, .04, -.36], [x, 1.08, -.36], [x, 1.12, -.31], [x, 1.12, .31], [x, 1.08, .36], [x, .04, .36]], .013), bar([[x, .5, -.36], [x, .5, .36]], .01)] + [bar([[x, .5, z], [x, 1.12, z]], .0065, sides=6) for z in (-.24, -.12, 0, .12, .24)] + [sph(.05, .05, .05, x, 0, z, RUBBER, sides=8) for z in (-.36, .36)])],
        *[bar([[-.62, y, -.36], [.62, y, -.36]], .013) for y in (.5, 1.07)], *[bar([[-.54 + i * .09, .5, -.36], [-.54 + i * .09, 1.07, -.36]], .0065, sides=6) for i in range(13)],
        b(1.2, .03, .68, 0, .46, 0, ENAMEL), b(1.18, .11, .66, 0, .49, 0, WHITE, r=.04), b(.3, .07, .46, -.42, .59, 0, "#f8f5ea r0.95", r=.032), b(.82, .035, .64, .17, .585, 0, "#e8d9b4 r0.95", r=.016),
        *[b(.05, .008, .645, x, .615, 0, QUILT) for x in (-.12, .02, .16, .3, .44)], prism([[0, .055], [.017, .017], [.055, .017], [.024, -.008], [.034, -.045], [0, -.02], [-.034, -.045], [-.024, -.008], [-.055, .017], [-.017, .017]], .008, -.635, .86, 0, BRASS, turn=[0, 90, 0]),
        hit(1.28, .56, .76, 0, 0, 0)], script=S + "crib", lods=True),
    "hospital_children_goose": prop([hit(.4, .5, .9, 0, 0, 0)], script=S + "goose"),
    "hospital_children_play_table": prop([s(1.44, .03, 1.02, 0, .47, 0, BIRCH, r=.012), b(1.444, .008, 1.024, 0, .478, 0, COBALT), b(1.38, .004, .96, 0, .5, 0, "#e9dcb6 r0.9"), *[s(.055, .47, .055, x, 0, z, BIRCH, r=.016) for x in (-.65, .65) for z in (-.44, .44)], b(1.3, .07, .03, 0, .4, .44, BIRCH), b(1.3, .07, .03, 0, .4, -.44, BIRCH)]),
    "hospital_children_train": prop([], script=S + "train"),
    "hospital_children_blocks": prop([], script=S + "blocks"),
    "hospital_children_stool": prop([lathe([[0, 0], [.13, 0], [.15, .012], [.15, .03], [.14, .04], [0, .042]], 0, .28, 0, "#7a221a r0.6"), *[tube([[.08 * math.cos(a), .285, .08 * math.sin(a)], [.14 * math.cos(a), .0, .14 * math.sin(a)]], .013, BIRCH) for a in (.8, 2.9, 5.0)], hit(.26, .3, .26, 0, 0, 0)], seats=[seat(0, .32, 0, w=.36, d=.36)], lods=True),
    "hospital_children_rug": prop(rug([(1.28, "#22459c r0.98"), (1.18, "#efe4c8 r0.98"), (.98, "#7a221a r0.98"), (.9, "#efe4c8 r0.98"), (.5, "#e0b04a r0.98"), (.42, "#efe4c8 r0.98")]), lods=True),
    "hospital_children_shelf": prop(shelf()),
    "hospital_children_book": prop([], script=S + "book"),
    "hospital_children_bowl": prop([], script=S + "bowl"),
    "hospital_children_growth": prop([], script=S + "growth"),
    "hospital_children_lollipops": prop([], script=S + "lollipops"),
    "hospital_children_frieze": prop([], script=S + "frieze"),
    # Nurse Bell's desk, with its lamp, and a chair.
    "hospital_children_desk": prop([
        s(1.15, .035, .58, 0, .72, 0, BIRCH, r=.01), b(1.154, .008, .584, 0, .728, 0, COBALT), s(.34, .64, .52, .38, .08, -.01, BIRCH), b(.32, .08, .48, .38, 0, -.02, "#17307f r0.4"), s(.03, .72, .52, -.55, 0, 0, BIRCH), b(1.1, .3, .02, 0, .42, -.25, BIRCH),
        *[q for i in range(3) for q in (b(.3, .185, .014, .38, .1 + i * .2, .255, "#d9a866 r0.4", r=.005), tube([[.34, .2 + i * .2, .262], [.34, .2 + i * .2, .28], [.42, .2 + i * .2, .28], [.42, .2 + i * .2, .262]], .005, STEEL))],
        b(.5, .004, .36, -.12, .755, .03, "#17307f r0.9"), cyl(.15, .02, -.44, .755, -.14, COBALT), tube([[-.44, .77, -.14], [-.44, 1.02, -.16], [-.41, 1.1, -.12], [-.37, 1.12, -.06]], .007, STEEL),
        lathe([[.02, .08], [.05, .065], [.1, 0], [.105, 0], [.055, .07], [.02, .088]], -.36, 1.05, -.04, COBALT, turn=[-16, 0, -10]), sph(.065, .065, .065, -.358, 1.05, -.038, "#fff0d0 r0.3 g2", sides=12),
        lathe([[0, 0], [.03, 0], [.034, .08], [.03, .08], [.028, .01], [0, .01]], -.28, .755, -.2, "#7a221a r0.3"), *[tube([[-.28 + .01 * i, .77, -.2], [-.29 + .025 * i, .92, -.205 + .01 * i]], .0035, c, sides=6) for i, c in enumerate(("#e6b84a r0.4", "#22459c r0.4", "#d9a866 r0.6"))]], lods=True),
    "hospital_children_chair": prop([b(.4, .05, .4, 0, .43, 0, LEATHER, r=.02), *[tube([[x, 0, .19], [x, .44, .17]], .013, STEEL) for x in (-.18, .18)], *[tube([[x, 0, -.21], [x, .44, -.18], [x * .95, .86, -.25]], .013, STEEL) for x in (-.18, .18)], b(.38, .16, .03, 0, .68, -.225, LEATHER, r=.012, turn=[-8, 0, 0]), hit(.42, .46, .42, 0, 0, 0)], seats=[seat(0, .48, .02)], lods=True),
    "hospital_children_globe": prop(globe(0, 3.5, 0, .55, .36), lods=True),
    "hospital_children_baskets": prop([lathe([[0, 0], [.19, 0], [.23, .12], [.24, .26], [.22, .26], [.2, .05], [0, .03]], 0, 0, 0, CANE, solid=True), *[sph(.17, .16, .17, .1 * math.cos(i * 2.1), .17 + .03 * (i % 2), .1 * math.sin(i * 2.1), c, sides=14) for i, c in enumerate(("#22459c r0.98", "#efe4c8 r0.98", "#7a221a r0.98", "#e0b04a r0.98"))], *[tube([[.05 + .05 * i, .2, -.05], [.16 + .06 * i, .46, -.1 - .04 * i]], .005, "#d9a866 r0.5", sides=6) for i in range(2)]], lods=True),
}

BENCH_X, TABLE = 10.35, (9.55, -11.85)
BASSINETS = [(-14.1, "lamb"), (-13.05, "hedgehog"), (-12.0, "whale"), (-11.05, "mouse")]

PROPS = [
    P("children_frieze", "hospital_children_frieze", 0, 0),
    # The toys' ward
    P("children_table", "hospital_children_table", *TABLE),
    P("children_beds", "hospital_children_beds", BENCH_X, -9.53, 180),
    P("children_plaster", "hospital_children_plaster_bench", 4.46, -13.45, 90),
    P("children_tap", "hospital_children_tap", 4.46, -12.87, 90, spout=[0, 1.06, .0], fall=.17),
    P("children_growth", "hospital_children_growth", 4.11, -11.15, 90),
    P("children_stand", "hospital_children_stand", 6.25, -14.5), P("children_bowl", "hospital_children_bowl", 6.25, -14.5, y=.705),
    P("children_bed_1", "hospital_children_bed_blue", 7.85, -14.08), P("children_bed_2", "hospital_children_bed_red", 10.95, -14.08),
    # Play
    P("children_rug", "hospital_children_rug", 13.65, -12.2),
    P("children_play_table", "hospital_children_play_table", 13.65, -12.2), P("children_train", "hospital_children_train", 13.65, -12.2, y=.504), P("children_blocks", "hospital_children_blocks", 13.65, -12.2, y=.504),
    P("children_stool_1", "hospital_children_stool", 12.62, -12.2, 90), P("children_stool_2", "hospital_children_stool", 14.65, -11.95, -90),
    P("children_goose", "hospital_children_goose", 12.75, -13.95, 25),
    P("children_shelf", "hospital_children_shelf", 14.45, -14.6), P("children_book", "hospital_children_book", 14.4, -14.57, y=.85, yaw=8),
    # Nurse Bell
    P("children_desk", "hospital_children_desk", 14.35, -9.5, 180), P("children_chair", "hospital_children_chair", 14.45, -10.15, 0),
    P("children_lollipops", "hospital_children_lollipops", 13.94, -9.42, 180, y=.755),
    P("children_note", "document", 14.45, -9.6, 176, y=.76, text="hospital_children/bell"),
    # The nursery
    P("children_partition", "hospital_children_partition", 15.55, -12.72, 90),
    P("children_rules", "document", 15.5, -11.13, -90, y=1.5, text="hospital_children/rules", standing=True, fixed=True),
    *[P(f"children_bassinet_{i + 1}", "hospital_children_bassinet", 16.2, z, -90, newborn=who) for i, (z, who) in enumerate(BASSINETS)],
    P("children_cabinet", "hospital_children_cabinet", 17.0, -9.36, 180), P("children_scale", "hospital_children_scale", 16.95, -9.36, 180, y=.85),
    P("children_rocker", "hospital_children_rocker", 19.0, -10.0, -135),
    P("children_crib", "hospital_children_crib", 19.4, -12.0, -90), P("children_mobile", "hospital_children_mobile", 19.35, -12.0, y=3.5),
    P("children_night_stand", "hospital_children_stand", 19.35, -14.35), P("children_night_light", "hospital_children_night_light", 19.35, -14.35, -60, y=.705, ceiling=2.78, middle=[-.1, 2.45], wide=4.0),
    P("children_yarn", "hospital_children_baskets", 19.45, -10.95),
    # On the walls and the ceiling
    P("children_speaker", "hospital_speaker", 15.05, -9.11, 180, y=2.55), P("children_clock", "hospital_clock", 7.25, -9.11, 180, y=2.4),
    P("children_sign", "hospital_sign", 6, -9.11, 180, y=2.6, text="PASSAGE"), P("children_sign_ward", "hospital_sign", 9.9, -9.11, 180, y=2.52, text="TOYS' WARD", height=.075),
    P("children_sign_nursery", "hospital_sign", 15.55, -9.95, 90, y=2.4, text="NURSERY", height=.08, hangs=1.0),
    *[P(f"children_globe_{i + 1}", "hospital_children_globe", x, z) for i, (x, z) in enumerate([(6.3, -11.9), (11.4, -12.1), (14.0, -11.6), (17.9, -12.2)])],
]
LIGHTS = [
    Lt("children_light_door", 6.3, -11.9, 2.62, (.3, .3), 1.5, 7, WARM, panel=False), Lt("children_light_toys", 11.4, -12.1, 2.62, (.3, .3), 1.7, 7.5, WARM, panel=False),
    Lt("children_light_play", 14.0, -11.6, 2.62, (.3, .3), 1.3, 7, WARM, panel=False), Lt("children_light_nursery", 17.9, -12.2, 2.62, (.3, .3), 1.2, 7, WARM, panel=False),
    Lt("children_light_table", 10.05, -12.0, 1.62, (.15, .15), .9, 3, WARM, panel=False), Lt("children_light_desk", 14.7, -9.45, 1.02, (.12, .12), .7, 2.6, WARM, panel=False),
]
C = "Generated/Props/Children"
VIEWS = [
    view("children_beds", 10.35, -11.1, 180, -30), view("children_table", 9.55, -10.6, 0, -18), view("children_plaster", 6.2, -12.9, 100, -22), view("children_play", 12.0, -10.4, -50, -22),
    view("children_nursery", 15.9, -9.95, -40, -14), view("children_window", 14.6, -13.0, -90, -12), view("children_back", 15.2, -10.4, 75, -8), view("children_growth", 5.5, -11.1, 90, -10),
    view("children_desk", 13.6, -11.2, 200, -18), view("children_goose", 11.7, -12.7, -45, -22), view("children_bowl", 6.4, -13.6, 5, -32), view("children_scale", 17.0, -10.5, 180, -25),
    view("children_crib", 17.9, -12.4, -95, 0), view("children_corner", 17.6, -12.9, -50, -14),
    view("children_use_clinic", 9.55, -10.6, 0, station=C + "Table/Station", use=True), view("children_use_plaster", 6, -13, 90, station=C + "Plaster/OwnStation", use=True),
    view("children_use_blocks", 13, -10, 0, station=C + "Blocks/Station", use=True), view("children_use_book", 14, -13, 0, station=C + "Book/Station", use=True),
]
