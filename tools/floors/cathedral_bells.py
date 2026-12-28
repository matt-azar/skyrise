"""The bells: the ringing room and the clock room on 78, and the belfry over them on 79. Run cathedral.py, not this.

The ropes hang in a circle at RING, under the bells' frame at FRAME. The great clock stands in the
middle of its room with its dial on the west wall. Shapes come from tools/cathedral/bells_models.py.
"""
import json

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
    return prop(q, models=[made_of("pad_bells_long" if long > 2 else "pad_bells_short", 0, .474, .215)], seats=[{"at": [rn((i - (seats - 1) / 2) * (long - .1) / seats), .5, .2], "size": [.6, .9, .42]} for i in range(seats)])


def thing(name, x=0, y=0, z=0, yaw=0, k=None, turn=None):
    """A downloaded or sculpted model of another floor's, for a prop's `models`."""
    return model(name, x, y, z, yaw, k, None, turn)


def table(w, d):
    q = [s(w, .04, d, 0, .73, 0, OAK, r=.008), b(w - .12, .1, d - .12, 0, .63, 0, OAK)]
    q += [lathe([[0, 0], [.03, 0], [.035, .05], [.022, .09], [.034, .2], [.036, .42], [.024, .5], [.035, .56], [.035, .64], [0, .64]], x * (w / 2 - .09), 0, z * (d / 2 - .09), OAK, 12) for x in (-1, 1) for z in (-1, 1)]
    q += [b(w - .2, .035, .035, 0, .13, z * (d / 2 - .09), OAK) for z in (-1, 1)] + [hit(w - .1, .7, d - .1, 0, 0, 0)]
    return q


def _tea_table(boxes): return prop(boxes, script="cathedral/roof_tea")


def board(w, h):
    q = [b(w, h, .025, 0, -h / 2, .0125, BLACK), b(w + .12, .06, .05, 0, h / 2, .025, "#6b452a r0.5", r=.01), b(w + .12, .06, .05, 0, -h / 2 - .06, .025, "#6b452a r0.5", r=.01)]
    q += [b(.06, h, .05, x * (w / 2 + .03), -h / 2, .025, "#6b452a r0.5", r=.01) for x in (-1, 1)]
    q += [b(w - .06, .004, .003, 0, y, .026, GILT) for y in (h / 2 - .034, -h / 2 + .03)] + [b(.004, h - .06, .003, x * (w / 2 - .032), -h / 2 + .03, .026, GILT) for x in (-1, 1)]
    q += [prism([[-w * .32, 0], [w * .32, 0], [w * .2, .09], [.05, .13], [0, .2], [-.05, .13], [-w * .2, .09]], .035, 0, h / 2 + .05, .022, "#6b452a r0.5")]
    q += [lathe([[.032, 0], [.036, .008], [.02, .03], [.014, .055], [0, .062]], 0, h / 2 + .09, .05, GILT, 12)] # A little gilt bell
    return scripted(q, "board")


def framed(w, h):
    """An oak frame with a gilt slip for a picture of this size, its middle at the origin."""
    q = [b(w + .02, h + .02, .012, 0, -h / 2 - .01, .008, DARKOAK)]
    for k, (out, deep, m) in enumerate(((.045, .034, DARKOAK), (.012, .024, GILT))):
        at = out / 2 + (.012 if k == 0 else 0)
        q += [s(w + 2 * at + out, out, deep, 0, y - out / 2, deep / 2, m, r=.004) for y in (h / 2 + at, -h / 2 - at)] + [s(out, h + 2 * at - out, deep, x * (w / 2 + at), -h / 2 - at + out / 2, deep / 2, m, r=.004) for x in (-1, 1)]
    return scripted(q, "print")


def cross():
    """The crucifix on its bracket, with a candle on each side."""
    q = [s(.62, .035, .24, 0, 1.52, .12, OAK, r=.008), b(.5, .03, .18, 0, 1.49, .09, OAK)]
    q += [prism([[0, 0], [.17, .2], [.17, .23], [0, .23]], .035, x, 1.27, .0, OAK, turn=[0, -90, 0]) for x in (-.18, .18)]
    for x in (-.23, .23):
        q += [lathe([[0, 0], [.045, 0], [.045, .008], [.018, .02], [.012, .05], [.02, .06], [.012, .07], [.012, .1], [.034, .108], [.034, .114], [0, .114]], x, 1.555, .12, BRASS, 18), cyl(.022, .16, x, 1.665, .12, WAX), sph(.014, .034, .014, x, 1.832, .12, FLAME)]
    return prop(q, models=[thing("cathedral_cloister_crucifix", 0, 1.555, .085, 0, .5)])


def coats():
    q = [b(1.5, .11, .024, 0, 1.76, .012, OAK, r=.006), b(1.54, .02, .05, 0, 1.87, .025, OAK, r=.005)]
    for i in range(5):
        q.append(tube([[0, 0, 0], [0, -.012, .04], [0, .0, .068], [0, .034, .078]], .007, BRASS, -.6 + .3 * i, 1.81, .024, 8))
    return prop(q, models=[thing("basement_coat_navy", -.6, 1.8, .15, 6), thing("basement_coat_tan", 0, 1.8, .15, -5), thing("basement_coat_brown", .6, 1.8, .15, 3)])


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
    """Two coils of new rope, and two sallies, on pegs."""
    q = [b(.8, .1, .025, 0, 1.75, .0125, OAK, r=.006)]
    for x in (-.27, 0, .27):
        q.append(tube([[0, 0, 0], [0, 0, .09], [0, .035, .11]], .009, IRON, x, 1.79, .01, 8))
    q += [tube([[0, 0, 0], [.004, -.3, .006], [-.004, -.62, 0]], .0105, "#a88d62 r0.95", x, 1.78, .1, 8) for x in (-.022, .022)]
    q += [lathe([[0, 0], [.026, .01], [.036, .05], [.038, .25], [.037, .5], [.03, .56], [.012, .58], [0, .58]], 0, .62, .1, "#22387a r1", 16)]
    return prop(q, models=[thing("basement_rope_coil", x, 1.69, .06, k=1.75) for x in (-.27, .27)])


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


def oil_can(): return scripted([hit(.1, .2, .1, 0, 0, 0)], "oil", models=[thing("basement_oil_can_copper")])


def tools():
    """What a clockmaker leaves on a bench: a wheel out of the clock, a vise, a hammer, screwdrivers and a glass."""
    return prop([hit(.2, .2, .3, .5, 0, .06)], models=[{**art("wheels", "third"), "at": [-.42, .02, -.06], "turn": [0, 0, 90]}, thing("bench_vice_01", .5, .086, .06), thing("cross_pein_hammer", -.1, .015, -.14, turn=[90, 70, 0]), thing("screwdrivers_02", -.02, .014, .1, 30), thing("magnifying_glass_01", .2, .014, -.12, turn=[90, -35, 0])])


def stool():
    return prop([hit(.32, .45, .32, 0, 0, 0)], models=[made_of("stool_cobalt")], seats=[{"at": [0, .505, 0], "size": [.42, .7, .42]}])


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


def tube_wall():
    """The mouth of the speaking tube on the wall, and its pipe down through the floor."""
    made_ = {"scene": "res://art/models/cathedral_workshop/lodge.glb", "at": [0, 0, 0], "only": ["speaking_tube"]}
    return prop([], script=SCRIPTS + "tube", models=[made_], merge=True)


def rail_sign():
    """A board that hangs on the rail around the frame, between it and the top beam."""
    q = [b(.94, .3, .02, 0, -.15, .0, BLACK)] + [s(.98, .03, .036, 0, y, .0, OAK_LOOSE, r=.006) for y in (.15, -.18)] + [s(.03, .3, .036, x, -.15, .0, OAK_LOOSE, r=.006) for x in (-.475, .475)]
    q += [b(.03, .12, .012, x, .16, .0, IRON) for x in (-.36, .36)]
    return scripted(q, "sign")


def verse_board(w, h):
    """An oak board in a molded frame, held to the wall by four iron straps. Its back is at z = 0 and its middle at y = 0."""
    q = [b(w, h / 3 - .002, .02, 0, -h / 2 + h / 3 * i, .012, OAK_LOOSE) for i in range(3)]
    q += [s(w + .10, .05, .042, 0, y, .021, DARKOAK, r=.008) for y in (h / 2, -h / 2 - .05)] + [s(.05, h, .042, x * (w / 2 + .025), -h / 2, .021, DARKOAK, r=.008) for x in (-1, 1)]
    q += [b(w - .06, .006, .004, 0, y, .024, GILT) for y in (h / 2 - .036, -h / 2 + .03)] + [b(.006, h - .06, .004, x * (w / 2 - .033), -h / 2 + .03, .024, GILT) for x in (-1, 1)]
    q += [b(.045, .13, .006, x, y, .045, IRON, r=.002) for x in (-w * .36, w * .36) for y in (h / 2 - .015, -h / 2 - .115)]
    return prop(q)


BELFRY, PLACES = belfry()
PROPS = {
    "cathedral_bells_ring": lantern(), "cathedral_bells_bench": bench(2.3, 3), "cathedral_bells_bench_short": bench(1.3, 2), "cathedral_bells_board_big": board(1.16, 1.12), "cathedral_bells_board_bells": board(1.92, 1.16),
    "cathedral_bells_table": _tea_table(table(1.5, .6)), "cathedral_bells_workbench": prop(table(1.5, .62)), "cathedral_bells_chimes": chimes(), "cathedral_bells_spare_ropes": spare_ropes(),
    "cathedral_bells_dado_north": dado(7.42), "cathedral_bells_dado_west": dado(9.74), "cathedral_bells_dado_east": dado(4.7), "cathedral_bells_dado_short": dado(3.55),
    "cathedral_bells_box": prop([hit(.46, .18, .36, 0, 0, 0)], models=[{**model("step", only=["step"]), "scene": "res://art/models/cathedral_workshop/lodge.glb"}]), "cathedral_bells_verse": verse_board(4.1, .54),
    "cathedral_bells_tin": scripted([hit(.17, .13, .17, 0, 0, 0)], "tin", models=[thing("basement_candy_tin", 0, .021, 0)]), "cathedral_bells_chair": prop([hit(.4, .45, .4, 0, 0, 0)], models=[made_of("chair_oak")], seats=[{"at": [0, .48, .0], "size": [.42, .9, .42]}]),
    "cathedral_bells_cross": cross(), "cathedral_bells_coats": coats(), "cathedral_bells_print_chime": framed(.62, .738), "cathedral_bells_print_shepherds": framed(.62, .732),
    "cathedral_bells_clock": clock(), "cathedral_bells_oil": oil_can(), "cathedral_bells_tools": tools(), "cathedral_bells_stool": stool(),
    "cathedral_bells_belfry": BELFRY, "cathedral_bells_louver": louver(), "cathedral_bells_beams": beams(), "cathedral_bells_carillon": carillon(), "cathedral_bells_tube": tube_wall(), "cathedral_bells_sign": rail_sign(), "cathedral_bells_grease": prop([hit(.36, .2, .3, 0, 0, 0)], models=[thing("metal_toolbox", 0, .051, 0, 12)]),
}

ABOUT = json.loads((Path(__file__).resolve().parents[2] / "data/cathedral/bells_ring.json").read_text())["bells"]
STOPS = [-.86, -.77, -.38, -.21, -.01]
BELLS = [["The Bells of Saint Peter", .085, .035]] + [[[str(i + 1), q["name"], q["note"], q["weight"].replace("hundredweight", "cwt"), q["line"].split(". I ")[0].rstrip(".") + ".   " + (q["from"] if i < 7 else "")], .047, .05] for i, q in enumerate(ABOUT)] + [["Cast in 1930 and hung in this tower in 1931.", .032, 0]]


def peal(title, day, method, hours, names, conductor):
    """A peal board: the day, what was rung, how long it took and who rang each bell."""
    rows = [[title, .078, .032], [day, .034, .024], [f"5,040 changes of {method}", .05, .02], [f"in {hours}", .036, .04]]
    return rows + [[f"{('Treble', '2', '3', '4', '5', '6', '7', 'Tenor')[i]}    {name}{', conductor' if i == conductor else ''}", .046, .024] for i, name in enumerate(names)]


FIRST = peal("The First Peal", "June 29, 1931, the consecration of this church", "Grandsire Triples", "3 hours and 12 minutes", ["Alice Moyle", "William Carter", "Edith Carter", "Henry Dobbs", "Frank Ellery", "George Trent", "Samuel Pike", "Walter Dunn"], 6)
CHRISTMAS = peal("Christmas Peal", "Saturday, December 23, 1961", "Plain Bob Triples", "3 hours and 4 minutes", ["Ruth Ellery", "Ines Sorrel", "Anselm Fay", "Fenwick Hale", "Ambrose Quill", "Martin Tolliver", "Hester Vane", "Osric Lund"], 6)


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
    put(C, "cross", "cross", -16.15, N, 0)
    put(C, "coats", "coats", -18.85, N, 0)
    put(C, "spare", "spare_ropes", -13.45, N, 0)
    # East wall: the bells' board and the old rules, then the door, then the table
    put(C, "names", "board_bells", E, -12.95, -90, 1.8, lines=BELLS, stops=STOPS, wide=1.92, tall=1.16)
    a.append(paper("bells_rules", E - .012, -10.93, -90, 1.68, "cathedral_bells/rules", C, standing=True, fixed=True))
    a.append(paper("bells_service", E - .012, -8.3, -90, 1.62, "cathedral_bells/service", C, standing=True))
    put(C, "chair", "chair", -12.74, -8.3, -90)
    put(C, "table", "table", -12.76, -7.12, -90, high=.77)
    put(C, "chime_print", "print_chime", E, -7.12, -90, 1.68, picture="chime", width=.62, height=.738, says="Thirteen bells for Christ Church, Cambridge, Massachusetts. Wood engraving after Winslow Homer, 1860.")
    put(C, "tin", "tin", -12.64, -6.5, -70, .77)
    a.append(paper("bells_how", -12.9, -7.62, -96, .772, "cathedral_bells/how", C))
    a.append(paper("bells_methods", -12.92, -6.62, -84, .772, "cathedral_bells/methods", C))
    # South wall
    put(C, "first", "board_big", -16.72, -5.11, 180, 1.8, lines=FIRST, wide=1.16, tall=1.12)
    put(C, "short", "board_big", -15.18, -5.11, 180, 1.8, lines=CHRISTMAS, wide=1.16, tall=1.12)
    put(C, "chimes", "chimes", -18.6, -5.11, 180)
    # Clock room
    put(C, "clock", "clock", *CLOCK)
    put(C, "workbench", "workbench", -12.76, .22, -90)
    put(C, "oil", "oil", -12.66, .22, -20, .77)
    put(C, "tools", "tools", -12.72, .22, -90, .77)
    put(C, "stool", "stool", -13.32, .3, -100)
    a.append(paper("bells_clock_book", -12.92, .24, -94, .772, "cathedral_bells/clock", C))
    put(C, "shepherds", "print_shepherds", -16.35, -4.89, 0, 1.7, picture="shepherds", width=.62, height=.732, says="The angel appearing to the shepherds. Etching by Rembrandt, 1634.")
    for i, (words, y) in enumerate((("SO TEACH US TO NUMBER OUR DAYS, THAT WE", 4.36), ("MAY APPLY OUR HEARTS UNTO WISDOM.  PSALM 90:12", 4.14))):
        a.append(carve(f"bells_verse_{i + 1}", W + .012, CLOCK[1] - .62, 90, y, words, .13, C, "#d8b05c r0.55", .06, .008))
    put(C, "verse", "verse", W, CLOCK[1] - .62, 90, 4.25)
    put(C, "clock_chair", "chair", -15.45, -4.63, 0)
    # Belfry
    put(B, "belfry", "belfry", *FRAME, places=PLACES)
    for i, (x, z, yaw) in enumerate(((-20, -12.4, 90), (-20, -6.85, 90), (-20, -1.3, 90), (-17.9, -15, 0), (-14.4, -15, 0))):
        put(B, f"louver_{i + 1}", "louver", x, z, yaw, 1.2)
    put(B, "beams", "beams", -16.15, 0)
    put(B, "carillon", "carillon", *CARILLON)
    a.append(paper("bells_carillon_note", CARILLON[0] + .385, CARILLON[1] - .048, 0, 1.47, "cathedral_bells/carillon", B, standing=True))
    put(B, "tube", "tube", E, -8.05, -90)
    put(B, "sign", "sign", FRAME[0] + 2.27, -9.4, 90, 1.7)
    put(B, "sign_south", "sign", -14.75, FRAME[1] + bells_models.FRAME_LONG / 2 + .08, 0, 1.7)
    a.append(carve("bells_praise", CARILLON[0], CARILLON[1] - .5, 0, 3.51, "PRAISE HIM UPON THE LOUD CYMBALS.  PSALM 150:5", .085, B, "#d8b05c r0.55", .06, .008))
    put(B, "toolbox", "grease", -19.5, -14.5, 30)
    put(B, "bench", "bench_short", W, -4.35, 90)
    lights = [glow("bells_ringing", *RING, 2.0, 1.5, 8, storey=C), glow("bells_ringing_day", -19.3, -10, 2.4, .7, 7, DUSK, C), glow("bells_table", -13.0, -7.1, 1.9, .5, 4, storey=C),
              glow("bells_dial", -19.2, -1.85, 2.5, 1.3, 7, DUSK, C), glow("bells_bench", -13.2, .2, 1.9, .8, 5, storey=C), glow("bells_clock_lamp", -14.8, -1.0, 3.2, .7, 6, storey=C),
              glow("bells_dusk_west", -19.2, -12.4, 2.9, .9, 7, DUSK, B, rep=(1, 3, 0, 5.55)), glow("bells_dusk_north", -16.1, -14.3, 2.9, .9, 7, DUSK, B), glow("bells_carillon_lamp", -15.2, -2.6, 2.3, .8, 6, storey=B), glow("bells_stair_lamp", -13.0, -8.4, 2.6, .8, 6, storey=B)]
    return {"props": a, "lights": lights}


VIEWS = [
    {"name": "ringing_room", "level": 78, "at": [-13.3, 1.67, -5.8], "yaw": 38, "pitch": 4},
    {"name": "boards", "level": 78, "at": [-17.6, 1.67, -8.0], "yaw": 215, "pitch": 2},
    {"name": "names", "level": 78, "at": [-14.1, 1.67, -12.9], "yaw": 270, "pitch": 3},
    {"name": "table", "level": 78, "at": [-14.7, 1.67, -7.6], "yaw": 272, "pitch": -8},
    {"name": "cross", "level": 78, "at": [-16.1, 1.67, -11.6], "yaw": 0, "pitch": 2},
    {"name": "clock_room", "level": 78, "at": [-12.9, 1.67, -2.3], "yaw": 86, "pitch": 9},
    {"name": "clock_close", "level": 78, "at": [-15.7, 1.67, -1.4], "yaw": 85, "pitch": -4},
    {"name": "workbench", "level": 78, "at": [-14.1, 1.67, -.3], "yaw": 250, "pitch": -18},
    {"name": "belfry", "level": 79, "at": [-12.9, 1.67, -9.4], "yaw": 85, "pitch": 0},
    {"name": "tube", "level": 79, "at": [-12.85, 1.67, -8.0], "yaw": 270, "pitch": -12},
    {"name": "walkway", "level": 79, "at": [-12.95, 1.67, -13.9], "yaw": 183, "pitch": -4},
    {"name": "from_attic", "level": 79, "at": [-14.6, 1.67, .5], "yaw": 5, "pitch": 2},
    {"name": "carillon", "level": 79, "at": [-14.4, 1.67, -.4], "yaw": 28, "pitch": 14},
    {"name": "tenor", "level": 79, "at": [-19.5, 1.67, -12.1], "yaw": 270, "pitch": -22},
    {"name": "west_walk", "level": 79, "at": [-19.35, 1.67, -5.4], "yaw": 0, "pitch": -8},
    {"name": "keyboard", "level": 79, "at": [-16.1, 1.67, -2.4], "yaw": 0, "pitch": -10, "station": "Generated/Props/BellsCarillon/Station", "use": True},
    {"name": "rope", "level": 78, "at": [-16.2, 1.67, -7.6], "yaw": 0, "pitch": 4, "station": "Generated/Props/BellsRing/Rope4", "use": True, "call": ["skip_to", "hunt", 32.0]},
    {"name": "swinging", "level": 79, "at": [-13.2, 1.67, -7.0], "yaw": 48, "pitch": 6},
    {"name": "verse", "level": 78, "at": [-14.6, 1.67, -1.9], "yaw": 90, "pitch": 26},
    {"name": "step", "level": 78, "at": [-17.6, 1.67, -10.3], "yaw": 70, "pitch": -38, "fov": 55},
]
