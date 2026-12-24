"""The bells: the ringing room and the clock room on 78, and the belfry over them on 79. Run cathedral.py, not this.

The ropes hang in a circle at RING, under the bells' frame at FRAME. The great clock stands in the
middle of its room with its dial on the west wall. Shapes come from tools/cathedral/bells_models.py.
"""
from cathedral_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "cathedral"))
import bells_clock
import bells_models

SCRIPTS = "cathedral/bells_"
C, B = CLERESTORY, ROOF
RING = (-16.2, -10.1)
FRAME = (-16.2, -10.55)
CLOCK = (-17.3, -1.23)
CARILLON = (-16.1, -3.5)
W, N, E = -19.84, -14.84, -12.42 # Faces of the walls
PANEL = "#2c1d15 r0.55"
BLACK = "#16130f r0.45"
TALL = 2.45 # The front of the frame


def art(file, *only, x=0, y=0, z=0, yaw=0):
    return {"scene": f"res://art/models/cathedral_bells/{file}.glb", "at": [rn(x), rn(y), rn(z)], "only": list(only), **({"turn": [0, yaw, 0]} if yaw else {})}


def scripted(boxes, script, **k): return prop(boxes, script=SCRIPTS + script, **k)


# --- The ringing room ---------------------------------------------------------------------------

def lantern():
    """A four-sided paper lantern on the spider's iron, over the middle of the ring."""
    q, H, LO, UP = [], .56, 1.86, 2.72
    for s1 in (-1, 1):
        for s2 in (-1, 1):
            q += [b(.04, UP - LO, .04, s1 * H, LO, s2 * H, OAK_LOOSE)]
        q += [b(2 * H + .04, .04, .04, 0, y, s1 * H, OAK_LOOSE) for y in (LO, UP - .02)] + [b(.04, .04, 2 * H - .04, s1 * H, y, 0, OAK_LOOSE) for y in (LO, UP - .02)]
    q += [prism([[-.62, 0], [.62, 0], [.06, .26], [-.06, .26]], .1, 0, UP + .02, 0, IRON, turn=[0, yaw, 0]) for yaw in (0, 90)]
    q += [cyl(.024, 1.7, 0, 2.98, 0, IRON), lathe([[0, 0], [.03, 0], [.09, .03], [.09, .05], [.03, .08], [0, .08]], 0, 4.6, 0, IRON), cyl(.1, .03, 0, 1.87, 0, BRASS), cyl(.05, .09, 0, 1.90, 0, WAX), sph(.022, .05, .022, 0, 2.0, 0, FLAME)]
    q += [b(1.1, .02, .03, 0, 1.86, 0, IRON), b(.03, .02, 1.1, 0, 1.86, 0, IRON)]
    # The spider's arms, where ropes are hung up out of the way
    for i in range(8):
        a = math.radians(202.5 + 45 * i)
        q.append(tube([[0, 0.12, 0], [.12 * math.cos(a), .02, .12 * math.sin(a)], [.2 * math.cos(a), 0, .2 * math.sin(a)], [.23 * math.cos(a), .06, .23 * math.sin(a)]], .007, IRON, 0, 3.3, 0, 6))
    # Where the ropes come through the ceiling: turned guides, and mats under them
    for i in range(8):
        a = math.radians(202.5 + 45 * i)
        x, z = 1.9 * math.cos(a), 1.9 * math.sin(a)
        q.append(lathe([[.05, 0], [.095, 0], [.105, .02], [.095, .035], [.05, .035]], x, 4.665, z, PALEOAK, 20))
        q.append(cyl(.72, .012, x * 1.28, 0, z * 1.28, "#6d5a3c r1"))
        q.append(lathe([[.31, 0], [.36, 0], [.36, .016], [.31, .016]], x * 1.28, 0, z * 1.28, "#22387a r1", 28))
    return scripted(q, "ring")


def bench(long, seats):
    q = [s(long, .045, .38, 0, .43, .21, OAK, r=.01), b(long, .5, .03, 0, .5, .03, OAK), b(long, .05, .06, 0, 1.0, .035, OAK, r=.01), b(long - .1, .07, .03, 0, .35, .36, OAK), hit(long, .43, .3, 0, 0, .2)]
    for x in ([-long / 2 + .12, long / 2 - .12] + ([0] if long > 2 else [])):
        q += [b(.05, .43, .34, x, 0, .2, OAK), b(.07, .05, .38, x, 0, .2, OAK)]
    q.append(b(long - .16, .03, .32, 0, .472, .215, COBALT_LOOSE, r=.012))
    return prop(q, seats=[{"at": [rn((i - (seats - 1) / 2) * (long - .1) / seats), .5, .2], "size": [.6, .9, .42]} for i in range(seats)])


def table(w, d):
    q = [s(w, .04, d, 0, .73, 0, OAK, r=.008), b(w - .12, .1, d - .12, 0, .63, 0, OAK)]
    q += [lathe([[0, 0], [.03, 0], [.035, .05], [.022, .09], [.034, .2], [.036, .42], [.024, .5], [.035, .56], [.035, .64], [0, .64]], x * (w / 2 - .09), 0, z * (d / 2 - .09), OAK, 12) for x in (-1, 1) for z in (-1, 1)]
    q += [b(w - .2, .035, .035, 0, .13, z * (d / 2 - .09), OAK) for z in (-1, 1)] + [hit(w - .1, .7, d - .1, 0, 0, 0)]
    return q


def board(w, h):
    q = [b(w, h, .025, 0, -h / 2, .0125, BLACK), b(w + .12, .06, .05, 0, h / 2, .025, "#6b452a r0.5", r=.01), b(w + .12, .06, .05, 0, -h / 2 - .06, .025, "#6b452a r0.5", r=.01)]
    q += [b(.06, h, .05, x * (w / 2 + .03), -h / 2, .025, "#6b452a r0.5", r=.01) for x in (-1, 1)]
    q += [b(w - .06, .004, .003, 0, y, .026, GILT) for y in (h / 2 - .034, -h / 2 + .03)] + [b(.004, h - .06, .003, x * (w / 2 - .032), -h / 2 + .03, .026, GILT) for x in (-1, 1)]
    q += [prism([[-w * .32, 0], [w * .32, 0], [w * .2, .09], [.05, .13], [0, .2], [-.05, .13], [-w * .2, .09]], .035, 0, h / 2 + .05, .022, "#6b452a r0.5")]
    q += [lathe([[.032, 0], [.036, .008], [.02, .03], [.014, .055], [0, .062]], 0, h / 2 + .09, .05, GILT, 12)] # A little gilt bell
    return scripted(q, "board")


def chimes():
    q = [b(1.05, .06, .2, 0, 1.72, .1, OAK, r=.01), b(1.05, .06, .2, 0, .88, .1, OAK, r=.01), b(.05, .9, .12, -.5, .86, .06, OAK), b(.05, .9, .12, .5, .86, .06, OAK), b(1.0, .84, .02, 0, .9, .01, PANEL), b(.96, .12, .02, 0, .82, .15, BLACK)]
    for i in range(8):
        x = (3.5 - i) * .105
        q += [cyl(.006, 2.92, x, 1.78, .1, "#8f7a55 r0.95"), cyl(.03, .02, x, 1.78, .12, BRASS)]
    q += [b(1.0, .05, .05, 0, 4.6, .1, IRON), hit(1.05, .95, .18, 0, .86, .09)]
    return scripted(q, "chimes")


def dado(long):
    """Oak panels along the foot of a wall."""
    n = max(1, round(long / .72))
    w = long / n
    q = [b(long, .93, .015, 0, 0, .0075, OAK), b(long, .13, .034, 0, 0, .017, OAK), b(long, .09, .03, 0, .84, .015, OAK), b(long, .035, .06, 0, .93, .03, OAK, r=.008)]
    q += [b(.08, .74, .028, rn(-long / 2 + min(max(i * w, .04), long - .04)), .12, .014, OAK) for i in range(n + 1)] + [b(w - .2, .56, .008, -long / 2 + (i + .5) * w, .21, .017, OAK, r=.003) for i in range(n)]
    return prop(q)


def spare_ropes():
    q = [b(.5, .08, .025, 0, 1.75, .0125, OAK)]
    for i, x in enumerate((-.15, .15)):
        q.append(tube([[0, 0, 0], [0, .0, .09], [0, .035, .11]], .008, IRON, x, 1.78, .01, 6))
        for k in range(4):
            r, y = .13 + .012 * k, 1.82 - .008 * k
            q.append(tube([[r * math.sin(2 * math.pi * j / 20), -r * 1.55 * (1 - math.cos(2 * math.pi * j / 20)) + r * 3.1, 0.0 + .01 * math.sin(j)] for j in range(21)], .0105, "#8f7a55 r0.95", x, y - r * 3.1, .055 + .018 * k, 6))
    q += [cyl(.07, .5, -.15, 1.1, .1, COBALT_LOOSE), cyl(.07, .5, .15, 1.06, .1, COBALT_LOOSE)]
    return prop(q)


# --- The clock room -----------------------------------------------------------------------------

def clock():
    q = [hit(.86, 1.9, 3.1, -.1, 0, 0), hit(.2, .75, 1.0, -.62, 0, -.3)]
    for z in (-3.42, 1.95): # Guides for the weights
        for x in (-.40, 0):
            q += [b(.05, 4.55, .06, x, .0, z, OAK), b(.02, 4.4, .02, x + (.035 if x < -.2 else -.035), .05, z, IRON)]
        q += [b(.52, .08, .42, -.2, 0, z, OAK), b(.5, .05, .08, -.2, 4.5, z, OAK), hit(.5, 3.9, .4, -.2, 0, z)]
    q += [b(.12, .1, 5.6, -.2, 4.6, -.735, OAK)]
    # The rod to the dial hangs from the ceiling
    q += [b(.02, 2.15, .02, -1.7, 2.47, bells_clock.CENTER[0], IRON), b(.05, .06, .05, -1.7, 2.42, bells_clock.CENTER[0], BRASS)]
    return scripted(q, "clock", models=[art("works", "frame"), art("dial", "dial", x=-2.5, y=2.45, z=-.62)])


def oil_can():
    return scripted([lathe([[0, 0], [.05, 0], [.052, .012], [.045, .02], [.04, .055], [.012, .085], [.009, .1], [0, .1]], 0, 0, 0, BRASS, 18), tube([[0, .0, 0], [.02, .05, 0], [.09, .1, 0]], .004, BRASS, 0, .095, 0, 6), tube([[-.04, .02, 0], [-.075, .035, 0], [-.07, .075, 0], [-.02, .08, 0]], .004, BRASS, 0, 0, 0, 6)], "oil")


def tools():
    """What a clockmaker leaves on a bench: a wheel, files, a vise, a bell jar over a small movement."""
    q = [cyl(.2, .008, -.3, 0, .02, BRASS), cyl(.05, .02, -.3, .008, .02, BRASS)]
    q += [b(.2, .012, .016, -.02 + .01 * i, 0, -.1 + .045 * i, "#54565a r0.4 m0.8", turn=[0, 8 * i, 0]) for i in range(3)] + [cyl(.022, .09, -.14 + .01 * i, .0, -.1 + .045 * i, PALEOAK, turn=[0, 0, 90]) for i in range(3)]
    q += [b(.12, .05, .08, .42, 0, .1, IRON), b(.03, .06, .1, .395, .05, .1, IRON), b(.03, .06, .1, .45, .05, .1, IRON), cyl(.014, .14, .42, .055, .19, "#77797c r0.3 m0.9", turn=[90, 0, 0])]
    return prop(q)


def stool():
    q = [cyl(.34, .035, 0, .45, 0, OAK_LOOSE), cyl(.3, .02, 0, .485, 0, LEATHER)] + [tube([[.13 * math.cos(a), 0, .13 * math.sin(a)], [0, -.44, 0]], .016, OAK_LOOSE) for a in ()]
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        q.append(tube([[.17 * math.cos(a), 0, .17 * math.sin(a)], [.11 * math.cos(a), .455, .11 * math.sin(a)]], .015, OAK_LOOSE, sides=8))
    q += [tube([[.15 * math.cos(math.pi / 4 + k * math.pi / 2), .15, .15 * math.sin(math.pi / 4 + k * math.pi / 2)] for k in range(5)], .009, OAK_LOOSE, sides=6), hit(.32, .45, .32, 0, 0, 0)]
    return prop(q, seats=[{"at": [0, .505, 0], "size": [.42, .7, .42]}])


# --- The belfry ---------------------------------------------------------------------------------

PITS = bells_models.pits()


def belfry():
    where = [[rn(PITS[n][0]), rn(PITS[n][1])] for n in range(1, 9)]
    long = bells_models.FRAME_LONG
    q = [hit(4.85, TALL, long + .05, -.125, 0, 0)]
    # Iron rails above the frame's sides, where hands have polished them
    for x in (-2.48, 2.23):
        q += [tube([[0, 0, -long / 2], [0, 0, long / 2]], .017, IRON, x, 1.92, 0, 8)] + [cyl(.026, .52, x, 1.42, z, IRON) for z in (-long / 2 + .05, -1.45, 0, 1.45, long / 2 - .05)]
    for z in (-long / 2 - .04, long / 2 + .04):
        q += [tube([[-2.36, 0, 0], [2.36, 0, 0]], .017, IRON, -.12, 1.92, z, 8)] + [cyl(.026, .82, x, 1.12, z, IRON) for x in (-2.44, -1.0, .6, 2.2)]
    return scripted(q, "belfry", models=[art("frame", "frame")]), where


def louver():
    """Sloping oak boards in an opening 2.2 wide and 3.2 high, in a frame, with the middle post."""
    q = [b(.08, 3.2, .26, x, 0, 0, OAK) for x in (-1.06, 0, 1.06)] + [b(2.2, .07, .3, 0, 0, 0, OAK), b(2.2, .07, .26, 0, 3.13, 0, OAK), hit(2.2, 3.2, .1, 0, 0, 0)]
    q += [b(1.0, .025, .27, x, .22 + .3 * k, 0, OAK, turn=[-34, 0, 0]) for k in range(10) for x in (-.53, .53)]
    q += [b(2.3, .05, .2, 0, -.05, .16, CARVED, r=.012)]
    return prop(q)


def beams():
    """Tie beams across the belfry, with braces to the walls."""
    q = []
    for z in (-13.95, -7.05, -1.05):
        q.append(b(7.5, .24, .2, 0, 4.95, z, OAK))
        for side in (-1, 1):
            q += [b(.16, 1.5, .16, side * 3.62, 3.5, z, OAK), b(1.35, .13, .13, side * 3.13, 4.36, z, OAK, turn=[0, 0, -side * 48])]
    return prop(q)


def carillon():
    q = []
    # The rack
    rows = [(3.44, -.55, 5.4), (4.1, -.27, 3.7), (4.62, .01, 2.7)]
    for y, z, long in rows:
        q += [b(long, .14, .12, 0, y, z, OAK), b(long - .1, .02, .135, 0, y - .005, z, IRON)]
    for x in (-2.75, 2.75):
        q += [s(.16, 4.95, .16, x, 0, -.55, OAK), b(.12, .12, 1.3, x, 0, -.4, OAK), b(.1, .9, .1, x, .1, -.2, OAK, turn=[-28, 0, 0])]
        q += [b(.12, .12, .75, x, 3.42, -.27, OAK), hit(.16, .5, .9, x, 0, -.35)]
    for x in (-1.9, 1.9):
        q += [b(.12, 1.65, .12, x, 3.44, -.41, OAK)]
    q += [b(3.9, .1, .12, 0, 5.06, -.41, OAK)]
    # The roller bar, which carries each wire across to its bell
    q += [b(5.3, .10, .06, 0, 2.60, -.32, OAK)] + [tube([[-2.6, 0, 0], [2.6, 0, 0]], .012, IRON, 0, y, z, 6) for y, z in ((2.62, -.26), (2.67, -.26))]
    q += [b(.05, .8, .06, x, 2.62, -.42, OAK) for x in (-2.0, 0, 2.0)]
    # The keyboard: cheeks, rails, a desk for the music, pedals and a mat
    for x in (-.56, .56):
        q += [b(.07, 1.66, .5, x, 0, 0, OAK), b(.09, .07, .62, x, 0, .03, OAK), b(.09, .05, .54, x, 1.66, 0, OAK, r=.01)]
    q += [hit(1.2, 1.7, .5, 0, 0, 0), b(1.05, .1, .09, 0, .90, -.02, OAK), b(1.05, .06, .09, 0, 1.18, -.05, OAK), b(1.05, .05, .05, 0, .86, .17, OAK), b(1.05, .014, .035, 0, .912, .17, "#7a1f22 r1"), b(1.05, .012, .03, 0, 1.055, .12, "#7a1f22 r1"), b(1.05, .03, .03, 0, 1.025, .12, OAK)]
    q += [b(.9, .42, .02, 0, 1.33, -.09, OAK, turn=[-11, 0, 0]), b(.6, .36, .003, 0, 1.36, -.078, PAPER, turn=[-11, 0, 0]), b(.9, .03, .07, 0, 1.31, -.04, OAK)]
    q += [b(1.05, .06, .06, 0, .22, -.1, OAK)] + [b(.05, .022, .42, (i - 6.5) * .072, .13, .16, PALEOAK, turn=[9, 0, 0]) for i in range(14)]
    # A wire from every baton to its bell
    bells = [list(range(72, 80)), list(range(80, 88)), list(range(88, 97))]
    mouth = lambda n: .70 * 2 ** (-(n - 72) / 12 * .86)
    steps = [0, .5, 1, 1.5, 2, 3, 3.5, 4, 4.5, 5, 5.5, 6]
    for r, notes in enumerate(bells):
        widths = [mouth(n) + .07 for n in notes]
        x = -sum(widths) / 2
        for n, wide in zip(notes, widths):
            black = n % 12 in (1, 3, 6, 8, 10)
            key = ((n - 72) // 12 * 7 + steps[n % 12] - 7) * .064
            to, z = x + wide / 2, rows[r][1]
            x += wide
            foot = 1.13 if black else .99
            q.append(b(.0028, 2.62 - foot, .0028, key, foot, -.02 if black else .03, "#77797c r0.4 m0.8"))
            q.append(b(max(abs(to - key), .02), .006, .006, (to + key) / 2, 2.66 + .012 * (n % 3), -.24 + .02 * (n % 5), IRON)) # Its roller
            q.append(b(.004, rows[r][0] - .72 * mouth(n) - 2.66, .004, to, 2.66, z + .02, "#77797c r0.4 m0.8"))
    q += [b(1.3, .012, .8, 0, 0, .78, "#4a3f30 r1")]
    return scripted(q, "carillon")


def tube_stand():
    q = [s(.12, 1.95, .1, 0, 0, 0, OAK), b(.3, .06, .3, 0, 0, 0, OAK), b(.62, .36, .025, 0, 1.55, .015, BLACK), b(.66, .03, .04, 0, 1.91, .015, OAK), b(.66, .03, .04, 0, 1.52, .015, OAK)]
    q += [tube([[0, 0, 0], [0, 1.22, 0], [0, 1.32, .02], [0, 1.36, .09]], .02, BRASS, .0, 0, .075, 10), lathe([[.018, 0], [.024, .02], [.045, .05], [.05, .055], [.044, .055], [.02, .025], [.0, .012]], 0, 1.335, .185, BRASS, 18, turn=[80, 0, 0])]
    return scripted(q, "tube")


def nest_shelf():
    return scripted([b(.62, .05, .62, 0, 1.08, 0, OAK), b(.06, .5, .06, -.2, .62, -.2, OAK, turn=[0, 45, 0]), hit(.6, 1.12, .6, 0, 0, 0), b(.09, 1.08, .09, .22, 0, .22, OAK)], "birds")


BELFRY, PLACES = belfry()
PROPS = {
    "cathedral_bells_ring": lantern(), "cathedral_bells_bench": bench(2.3, 3), "cathedral_bells_bench_short": bench(1.3, 2), "cathedral_bells_board_big": board(1.16, 1.12), "cathedral_bells_board_small": board(.92, .74),
    "cathedral_bells_table": prop(table(1.15, .6)), "cathedral_bells_workbench": prop(table(1.5, .62)), "cathedral_bells_chimes": chimes(), "cathedral_bells_spare_ropes": spare_ropes(),
    "cathedral_bells_dado_north": dado(7.42), "cathedral_bells_dado_west": dado(9.74), "cathedral_bells_dado_east": dado(4.7), "cathedral_bells_dado_short": dado(3.55),
    "cathedral_bells_box": prop([s(.46, .15, .36, 0, 0, 0, OAK_LOOSE, r=.008), b(.42, .02, .32, 0, .148, 0, "#6d5a3c r1")]),
    "cathedral_bells_tin": scripted([b(.24, .11, .17, 0, .004, 0, "#1f3f94 r0.4 m0.3", r=.008), b(.22, .005, .15, 0, .112, 0, "#cfc8b8 r0.4 m0.6")], "tin"),
    "cathedral_bells_clock": clock(), "cathedral_bells_oil": oil_can(), "cathedral_bells_tools": tools(), "cathedral_bells_stool": stool(),
    "cathedral_bells_belfry": BELFRY, "cathedral_bells_louver": louver(), "cathedral_bells_beams": beams(), "cathedral_bells_carillon": carillon(), "cathedral_bells_tube": tube_stand(), "cathedral_bells_nest": nest_shelf(),
}

SHORT = [["One Short", .085, .03], ["On the longest night there was rung in this tower", .03, .012], ["5,039 changes of Plain Bob Triples", .052, .014], ["in three hours and one minute", .03, .035],
         ["1  Ivy", .04, .008], ["2  Ines Sorrel", .04, .008], ["3  Anselm Fay", .04, .008], ["4  Fenwick Hale", .04, .008], ["5  Ambrose Quill", .04, .008], ["6  Tolliver", .04, .008], ["7  Hester Vane, conductor", .04, .008], ["8  Osric Lund", .04, .02]]
FIRST = [["The First Night", .062, .02], ["In 1912 these bells were rung for the first time", .029, .01], ["in this city:", .029, .014], ["1,260 changes of Plain Bob Triples", .037, .02], ["Three hundred people wrote to complain.", .029, .01], ["In the spring, when the bells were being oiled,", .029, .01], ["four hundred wrote to ask where they had gone.", .029, .01]]
HALF = [["For the Twelfth Boat", .062, .024], ["Every year on the night of December 12", .029, .012], ["one hour of rounds, half muffled", .044, .02], ["handstroke clear, backstroke like an answer", .029, .012], ["from a long way off.", .029, .03], ["Nobody speaks until it is morning.", .029, .01]]


def place():
    a = []
    put = lambda storey, id, kind, x, z, yaw=0, y=None, **k: a.append({**P(f"bells_{id}", f"cathedral_bells_{kind}", x, z, yaw, y, **k), "storey": storey})
    # Ringing room
    put(C, "ring", "ring", *RING)
    put(C, "box", "box", rn(RING[0] + 2.5 * math.cos(math.radians(202.5))), rn(RING[1] + 2.5 * math.sin(math.radians(202.5))), 68)
    put(C, "dado_north", "dado_north", -16.13, N, 0)
    put(C, "dado_west", "dado_west", W, -9.97, 90)
    put(C, "dado_east", "dado_east", E, -12.49, -90)
    put(C, "dado_door", "dado_short", E, -6.88, -90)
    put(C, "bench_north", "bench", -16.1, N + .03, 0)
    put(C, "bench_west", "bench_short", W + .03, -8.2, 90)
    put(C, "table", "table", -12.76, -6.45, -90)
    put(C, "tin", "tin", -12.72, -6.12, -84, .77)
    put(C, "short", "board_big", -15.35, -5.11, 180, 1.78, lines=_larger(SHORT, 1.25), wide=1.16, tall=1.12, one_short=True)
    put(C, "first", "board_small", E, -11.75, -90, 1.8, lines=_larger(FIRST, 1.35), wide=.92, tall=.74)
    put(C, "half", "board_small", E, -13.2, -90, 1.8, lines=_larger(HALF, 1.35), wide=.92, tall=.74)
    put(C, "chimes", "chimes", -18.6, -5.11, 180)
    put(C, "spare", "spare_ropes", -17.15, -5.11, 180)
    a.append(paper("bells_rules", E - .012, -7.65, -90, 1.62, "cathedral_bells/rules", C, standing=True, fixed=True))
    a.append(paper("bells_how", -12.86, -6.72, -96, .772, "cathedral_bells/how", C))
    a.append(paper("bells_methods", -12.62, -6.86, -80, .772, "cathedral_bells/methods", C))
    a.append(paper("bells_striking", -12.98, -6.42, -101, .772, "cathedral_bells/striking", C))
    # Clock room
    put(C, "clock", "clock", *CLOCK)
    put(C, "workbench", "workbench", -12.76, -3.95, -90)
    put(C, "oil", "oil", -12.7, -3.42, -70, .77)
    put(C, "tools", "tools", -12.72, -4.15, -90, .77)
    put(C, "stool", "stool", -13.3, .45, -100)
    a.append(paper("bells_clock_book", -12.88, -3.68, -94, .772, "cathedral_bells/clock", C))
    # Belfry
    put(B, "belfry", "belfry", *FRAME, places=PLACES)
    for i, (x, z, yaw) in enumerate(((-20, -12.4, 90), (-20, -6.85, 90), (-20, -1.3, 90), (-17.9, -15, 0), (-14.4, -15, 0))):
        put(B, f"louver_{i + 1}", "louver", x, z, yaw, 1.2)
    put(B, "beams", "beams", -16.15, 0)
    put(B, "carillon", "carillon", *CARILLON)
    a.append(paper("bells_carillon_note", CARILLON[0] + .385, CARILLON[1] - .048, 0, 1.47, "cathedral_bells/carillon", B, standing=True))
    put(B, "tube", "tube", -13.0, -6.6, 0)
    nx, nz = -19.52, -14.5
    at = lambda x, y, z, yaw: [rn(x - nx), y, rn(z - nz), yaw]
    low = [at(-19.42, 1.22, -14.42, 40), at(-19.74, 1.202, -6.4, 70), at(-19.74, 1.202, -7.3, 110), at(-14.0, 1.202, -14.74, -20), at(-19.74, 1.202, -1.0, 90), at(-18.5, 5.19, -7.05, 150)]
    high = [at(-17.6, 5.19, -13.95, 60), at(-15.2, 5.19, -7.05, 20), at(-14.1, 5.19, -7.05, -30), at(-14.4, 5.19, -13.95, 10), at(-17.0, 5.19, -1.05, 160), at(-16.6, 5.19, -7.05, 200)]
    a.append({**P("bells_nest", "cathedral_bells_nest", nx, nz, 0, low=low, high=high), "storey": B})
    put(B, "bench", "bench_short", W, -4.35, 90)
    lights = [glow("bells_ringing", *RING, 2.0, 1.5, 8, storey=C), glow("bells_ringing_day", -19.3, -10, 2.4, .7, 7, DUSK, C), glow("bells_table", -13.0, -6.6, 1.9, .5, 4, storey=C),
              glow("bells_dial", -19.2, -1.85, 2.5, 1.3, 7, DUSK, C), glow("bells_bench", -13.2, -3.9, 1.9, .8, 5, storey=C), glow("bells_clock_lamp", -14.8, -1.0, 3.2, .7, 6, storey=C),
              glow("bells_dusk_west", -19.2, -12.4, 2.9, .9, 7, DUSK, B, rep=(1, 3, 0, 5.55)), glow("bells_dusk_north", -16.1, -14.3, 2.9, .9, 7, DUSK, B), glow("bells_carillon_lamp", -15.2, -2.6, 2.3, .8, 6, storey=B), glow("bells_stair_lamp", -13.0, -8.4, 2.6, .8, 6, storey=B)]
    return {"props": a, "lights": lights}


def _larger(lines, by): return [[q[0], rn(q[1] * by), rn(q[2] * by)] for q in lines]


VIEWS = [
    {"name": "ringing_room", "level": 78, "at": [-12.9, 1.67, -7.0], "yaw": 50, "pitch": 5},
    {"name": "boards", "level": 78, "at": [-17.6, 1.67, -8.0], "yaw": 215, "pitch": 2},
    {"name": "clock_room", "level": 78, "at": [-13.2, 1.67, -1.6], "yaw": 92, "pitch": 4},
    {"name": "clock_close", "level": 78, "at": [-15.7, 1.67, -1.4], "yaw": 85, "pitch": -4},
    {"name": "belfry", "level": 79, "at": [-13.0, 1.67, -7.2], "yaw": 48, "pitch": 6},
    {"name": "carillon", "level": 79, "at": [-14.4, 1.67, -.4], "yaw": 28, "pitch": 14},
    {"name": "nest", "level": 79, "at": [-18.7, 1.67, -13.9], "yaw": 50, "pitch": -24},
    {"name": "one_short", "level": 78, "at": [-15.35, 1.67, -6.5], "yaw": 180, "pitch": 2},
    {"name": "keyboard", "level": 79, "at": [-16.1, 1.67, -2.4], "yaw": 0, "pitch": -10, "station": "Generated/Props/BellsCarillon/Station", "use": True},
    {"name": "rope", "level": 78, "at": [-16.2, 1.67, -7.6], "yaw": 0, "pitch": 4, "station": "Generated/Props/BellsRing/Rope4", "use": True, "call": ["skip_to", "hunt", 32.0]},
    {"name": "bells_swinging", "level": 79, "at": [-13.2, 1.67, -7.0], "yaw": 48, "pitch": 6},
]
