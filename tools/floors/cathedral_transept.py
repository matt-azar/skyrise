"""The north transept: a Foucault pendulum, the astronomical clock, brasses to rub, four chapels, and
the gallery and bridge above them. Run cathedral.py, not this.

The chapels lie east of x 15.3, from south to north: lamps, mariners, quiet, and the guilds. Models come
from tools/cathedral/transept_models.py, pictures from transept_art.py and sounds from
tools/audio/cathedral_transept.py. The pendulum hangs at the middle of the transept, from the fourth of
seven carved bosses, so if PENDULUM moves the boss has to move with it.
"""
from cathedral_kit import *

K = "cathedral_transept_"
SCRIPT = "cathedral/transept_"
GILT_MAT, BRASS_MAT, BLUE_MAT, VOID = K + "gilt", K + "brass", K + "blue", K + "void"
OAKL, STONE = OAK_LOOSE, CARVED_LOOSE
CLOTH = "#2f4a96 r0.95" # Lighter than the shared cobalt, which looks black where no lamp reaches
MID = 12.4 # The transept's middle line
PENDULUM = -7.04
LAMP, MARINERS, QUIET, GUILD = -1.07, -5.05, -9.03, -13.01 # The chapels' middles
LINES = [0.92, -3.06, -7.04, -11.02] # Between them
BOSSES = ["lamp", "frost", "harbor", "rope", "eleven", "morning", "ringing"]
BRASSES = [("shipmaster", 10.9, -2.5), ("maren", 12.4, -2.5), ("baker", 13.9, -2.5), ("mason", 10.9, -11.35), ("ringer", 12.4, -11.35), ("lost", 13.9, -11.35)]
PLANS = ["the island of Sund", "a pier, taken apart", "the crates", "the steamer", "the lifting engine", "the ribs", "one bay"]


def glb(file, node=None, x=0, y=0, z=0, turn=None, scale=None):
    return {**cut(f"transept_{file}", x, y, z, turn=turn, scale=scale), **({"only": [node]} if node else {})}


def dais():
    """The ring under the pendulum, 0.5 m high. Its top is laid on by the script."""
    drum = lathe([[0, 0], [1.56, 0], [1.56, .07], [1.5, .12], [1.42, .14], [1.42, .33], [1.45, .36], [1.52, .41], [1.52, .47], [1.48, .5], [1.452, .5], [1.45, .498], [0, .498]], 0, 0, 0, STONE, 64)
    q = [drum]
    for i in range(24): # Blind quatrefoils round the drum
        a = 2 * math.pi * (i + .5) / 24
        q.append(b(.24, .16, .02, math.sin(a) * 1.425, .155, math.cos(a) * 1.425, STONE, turn=[0, math.degrees(a), 0]))
        q.append(cyl(.1, .012, math.sin(a) * 1.436, .23, math.cos(a) * 1.436, GILT_MAT if i % 2 == 0 else BLUE_MAT, turn=[90, math.degrees(a), 0]))
    q += [{**hit(2.96, .5, 1.23, 0, 0, 0), "turn": [0, 45 * i, 0]} for i in range(4)]
    return prop(q, script=SCRIPT + "pendulum", lods=False)


def chair():
    """An oak chair with a rush seat, facing +Z."""
    q = []
    for side in (-1, 1):
        q += [cyl(.036, .44, side * .19, 0, .16, OAKL), cyl(.036, .93, side * .185, 0, -.18, OAKL, turn=[4, 0, 0]), sph(.045, .055, .045, side * .185, .915, -.21, OAKL, 10),
              b(.02, .022, .33, side * .19, .14, 0, OAKL), b(.02, .022, .33, side * .19, .26, 0, OAKL)]
    q += [b(.38, .022, .02, 0, .2, .16, OAKL), b(.37, .022, .02, 0, .2, -.17, OAKL), b(.43, .035, .4, 0, .425, 0, "#a98d56 r0.95", r=.014), b(.34, .007, .3, 0, .457, 0, "#96794a r1")]
    q += [b(.35, .075, .016, 0, .62 + .13 * i, -.188 - .009 * i, OAKL, r=.007) for i in range(3)]
    q += [b(.3, .02, .1, 0, .75, -.25, OAKL), b(.3, .06, .012, 0, .76, -.3, OAKL)] # A shelf for the next row's hymnal
    return prop(q + [hit(.42, .46, .4, 0, 0, 0), hit(.42, .5, .06, 0, .46, -.2)], seats=[{"at": [0, .465, .02], "size": [.44, .8, .42]}])


def kneeler():
    q = [b(.6, .05, .5, 0, 0, .1, OAKL, r=.01), b(.5, .11, .3, 0, .05, .16, CLOTH, r=.04)]
    for side in (-1, 1):
        q.append(prism([[-.2, 0], [.14, 0], [.02, .3], [.06, .78], [-.2, .78], [-.17, .4]], .03, side * .28, .05, -.05, OAKL, turn=[0, -90, 0]))
    q += [b(.62, .025, .27, 0, .82, -.12 + .05, OAKL, turn=[14, 0, 0]), b(.56, .62, .018, 0, .1, -.2, OAKL), b(.6, .02, .02, 0, .79, .05, OAKL), b(.11, .025, .16, .12, .845, -.08, "#1d2f66 r0.8", turn=[14, 8, 0])]
    return prop(q + [hit(.6, .16, .5, 0, 0, .1), hit(.6, .85, .22, 0, 0, -.12)], script=SCRIPT + "kneeler", seats=[{"at": [0, .3, .2], "size": [.55, .5, .36], "yaw": 180}])


def bench(long=1.15, deep=.36, blue=False):
    q = [b(long, .05, deep, 0, .41, 0, OAKL, r=.012)] + [prism([[-deep / 2 + .02, 0], [deep / 2 - .02, 0], [deep / 2 - .05, .2], [deep / 2 - .02, .41], [-deep / 2 + .02, .41], [-deep / 2 + .05, .2]], .045, s_ * (long / 2 - .12), 0, 0, OAKL, turn=[0, 90, 0]) for s_ in (-1, 1)]
    q += [b(long - .24, .07, .03, 0, .33, 0, OAKL)]
    if blue:
        q.append(b(long - .06, .045, deep - .04, 0, .46, 0, CLOTH, r=.02))
    n, top = max(1, round(long / .6)), .5 if blue else .46
    return prop(q + [hit(long, .46, deep, 0, 0, 0)], seats=[{"at": [rn((i - (n - 1) / 2) * long / n), top, 0], "size": [rn(long / n - .02), .7, deep + .06]} for i in range(n)])


def altar(extra=(), models=(), script=None, cloth=True, **k):
    q = [hit(1.6, .95, .55, 0, 0, 0)]
    if cloth:
        q += [b(1.36, .006, .5, 0, .951, 0, LINEN), b(.5, .008, .52, 0, .952, .005, CLOTH), b(.5, .26, .008, 0, .69, .272, CLOTH), b(.5, .02, .01, 0, .672, .272, GILT_MAT), b(.5, .012, .01, 0, .72, .273, GILT_MAT)]
        q += [b(1.36, .1, .006, 0, .852, .262, LINEN)]
    return prop(q + list(extra), models=[glb("altar")] + list(models), merge=True, script=script, **k)


def lamp_tree():
    q = [lathe([[0, 0], [.3, 0], [.28, .03], [.1, .06], [.04, .12], [.024, .2], [.02, .9], [.03, .93], [.018, .97], [.016, 1.8], [.034, 1.825], [.034, 1.84], [0, 1.84]], 0, 0, 0, IRON_MAT, 16)]
    for n, r, y, off in ((5, .4, .98, 0), (4, .29, 1.3, .5), (2, .18, 1.58, .25)):
        for i in range(n):
            a = math.pi / 2 + 2 * math.pi * (i + off) / n
            c, s_ = math.cos(a), math.sin(a)
            q.append(tube([[c * r * t, y - .1 + .1 * t ** 2 - .05 * math.sin(math.pi * t), s_ * r * t] for t in (0, .25, .5, .75, .95, 1)], .008, IRON_MAT))
            q.append(b(.08, .008, .08, c * r, y - .008, s_ * r, IRON_MAT, r=.003))
            q.append(b(.03, .05, .004, c * r * .55, y - .12, s_ * r * .55, IRON_MAT, turn=[0, math.degrees(-a) + 90, 0]))
    return prop(q + [hit(.62, .1, .62, 0, 0, 0), hit(.14, 1.8, .14, 0, 0, 0)], script=SCRIPT + "lamps")


def harbor():
    """A trough on two carved legs, long side toward +Z."""
    w, d, y = 1.44, .54, .78
    q = [b(w, .07, d, 0, y, 0, STONE), b(w, .13, .06, 0, y + .07, d / 2 - .03, STONE, r=.012), b(w, .13, .06, 0, y + .07, -d / 2 + .03, STONE, r=.012)]
    q += [b(.06, .13, d - .1, s_ * (w / 2 - .03), y + .07, 0, STONE, r=.012) for s_ in (-1, 1)]
    q += [b(w - .11, .005, d - .11, 0, .93, 0, "#10202c r0.06 m0.35")]
    q += [lathe([[0, 0], [.17, 0], [.17, .06], [.12, .1], [.09, .3], [.09, .5], [.13, .66], [.19, .74], [.19, .78], [0, .78]], s_ * .48, 0, 0, STONE, 8, turn=[0, 22.5, 0]) for s_ in (-1, 1)]
    # The quay and its lamp
    q += [b(.12, .05, .3, .6, .93, 0, "#6d675c r0.95"), lathe([[0, 0], [.035, 0], [.026, .16], [.036, .165], [.036, .175], [0, .175]], .61, .98, -.05, "#d9d3c4 r0.8", 14), cyl(.03, .035, .61, 1.155, -.05, FLAME), lathe([[.03, 0], [.012, .025], [0, .035]], .61, 1.19, -.05, "#7d1d2a r0.5", 12)]
    q += [b(.045, .035, .04, .59 + .03 * (i % 2), .98, .02 + .05 * i, "#d9d3c4 r0.9" if i % 2 else "#b9ad95 r0.9") for i in range(3)]
    q += [b(.17, .02, .24, -.45, .912 + .078, -.2, "#d8d0bb r0.95", turn=[0, 8, 0])] # Paper, on the rim
    return prop(q + [hit(w, 1.0, d, 0, 0, 0)], script=SCRIPT + "harbor")


def boat_board():
    """The twelve boats, in gilt on black, like a benefaction board."""
    q = [b(1.0, 1.25, .03, 0, 0, .015, "#15161a r0.5"), b(1.08, .05, .05, 0, -.04, .025, OAKL), b(1.08, .05, .05, 0, 1.24, .025, OAKL)] + [b(.05, 1.3, .05, s_ * .515, -.03, .025, OAKL) for s_ in (-1, 1)]
    return prop(q + [prism([[-.54, 0], [.54, 0], [0, .24]], .04, 0, 1.29, .02, OAKL)], models=[glb("emblems", "eleven", 0, 1.38, .035, scale=.075)])


def lectern():
    q = [lathe([[0, 0], [.22, 0], [.22, .05], [.17, .08], [.06, .14], [.045, .2], [.05, .5], [.07, .54], [.045, .58], [.045, .9], [.08, .97], [0, .97]], 0, 0, 0, OAKL, 8, turn=[0, 22.5, 0]), b(.7, .035, .5, 0, 1.01, 0, OAKL, r=.01), b(.6, .05, .4, 0, .965, 0, OAKL, r=.015)]
    return prop(q + [hit(.4, 1.0, .4, 0, 0, 0)])


def cupboard():
    w, d = 1.0, .36
    q = [b(w, .08, d, 0, 0, d / 2, OAKL), b(w, .05, d, 0, .95, d / 2, OAKL), b(w + .06, .05, d + .04, 0, 1.88, d / 2, OAKL, r=.01), b(w, 1.88, .025, 0, 0, .0125, OAKL)]
    q += [b(.04, 1.88, d - .02, s_ * (w / 2 - .02), 0, d / 2, OAKL) for s_ in (-1, 1)] + [b(w - .08, .02, d - .08, 0, y, d / 2 - .02, OAKL) for y in (1.05, 1.312, 1.567)]
    q += [b(w - .08, .8, .03, 0, .1, d - .03, OAKL)] + [b(.36, .6, .012, s_ * .23, .2, d - .013, OAKL, r=.004) for s_ in (-1, 1)]
    q += [prism([[-.53, 0], [.53, 0], [.3, .1], [0, .2], [-.3, .1]], .03, 0, 1.93, d - .01, OAKL)]
    q += [hit(w, 1.0, d, 0, 0, d / 2), hit(w, 2.0, .06, 0, 0, .03)]
    return prop(q, script=SCRIPT + "dole", models=[glb("emblems", "eleven", 0, 2.0, d + .01, scale=.055)])


def table(w=1.35, d=.55):
    q = [b(w, .05, d, 0, .81, 0, OAKL, r=.008), b(w - .16, .09, .025, 0, .72, d / 2 - .07, OAKL), b(w - .16, .09, .025, 0, .72, -d / 2 + .07, OAKL), b(w - .2, .04, .05, 0, .14, 0, OAKL)]
    for sx in (-1, 1):
        q.append(b(.06, .05, d - .06, sx * (w / 2 - .1), .13, 0, OAKL))
        for sz in (-1, 1):
            q.append(lathe([[0, 0], [.034, 0], [.034, .14], [.02, .18], [.036, .32], [.03, .5], [.02, .56], [.034, .62], [.034, .81], [0, .81]], sx * (w / 2 - .1), 0, sz * (d / 2 - .08), OAKL, 10))
    return q + [hit(w, .86, d, 0, 0, 0)]


def dough_table():
    q = table() + [b(.62, .018, .44, .28, .861, 0, "#b98f5c r0.8", r=.004), b(.24, .1, .16, -.5, .861, -.14, "#cdb98e r0.95", r=.03), lathe([[0, 0], [.06, 0], [.085, .06], [.08, .065], [.055, .02], [0, .015]], -.22, .861, -.13, "#8a6a45 r0.8", 16), sph(.11, .05, .11, -.22, .885, -.13, "#e6dfcf r1", 12)]
    return prop(q, script=SCRIPT + "dough", merge=True)


def scales_table():
    q = table(1.5) + [lathe([[0, 0], [.11, 0], [.14, .06], [.145, .065], [.13, .06], [.1, .012], [0, .01]], .62, .861, .08, "#8a6a45 r0.9", 18)]
    return prop(q, script=SCRIPT + "scales", merge=True)


def tool_board():
    """Tools of the masons and the bakers, hung on a board. The wall is at z = 0."""
    q = [b(1.7, 1.1, .02, 0, 0, .01, OAKL), b(1.78, .05, .04, 0, -.03, .02, OAKL), b(1.78, .05, .05, 0, 1.08, .025, OAKL), b(1.7, .025, .17, 0, .2, .085, OAKL)]
    iron, wood = "#5d6166 r0.45 m0.75", "#8a6a45 r0.7"
    q += [b(.03, .3, .02, -.7, .55, .035, wood), b(.15, .09, .07, -.7, .84, .045, iron, r=.012)] # A lump hammer
    q += [lathe([[0, 0], [.02, 0], [.024, .1], [.06, .14], [.08, .2], [.075, .3], [0, .31]], -.5, .5, .06, wood, 16)] # A mallet
    for i, w in enumerate((.02, .035, .055, .075)): # Chisels
        q += [cyl(.018, .22, -.34 + i * .1, .62, .035, iron), prism([[-w / 2, 0], [w / 2, 0], [.008, .07], [-.008, .07]], .012, -.34 + i * .1, .56, .035, iron), cyl(.024, .02, -.34 + i * .1, .84, .035, iron)]
    q += [prism([[0, 0], [.014, 0], [.075, .44], [.06, .45]], .01, .12, .5, .035, iron), prism([[0, 0], [-.014, 0], [-.075, .44], [-.06, .45]], .01, .27, .5, .036, iron), cyl(.05, .016, .195, .93, .038, iron, turn=[90, 0, 0])] # Dividers
    q += [b(.03, .75, .02, .5, .24, .04, wood), prism([[-.09, 0], [.09, 0], [.12, .06], [.12, .2], [.08, .26], [-.08, .26], [-.12, .2], [-.12, .06]], .014, .5, .78, .04, wood)] # A baker's peel
    q += [cyl(.055, .3, .74, .56, .05, wood), cyl(.025, .46, .74, .48, .05, wood)] # A rolling pin
    q += [prism([[0, 0], [.03, 0], [.03, .27], [.2, .27], [.2, .3], [0, .3]], .008, -.12, .24, .15, iron)] # A square, on the shelf
    return prop(q)


def rail_():
    """Where rubbings hang, over a shelf with paper and wax. The wall is at z = 0."""
    q = [cyl(.026, 3.0, 0, 2.02 - 1.5, .09, OAKL, turn=[0, 0, 90])] + [b(.04, .07, .1, x, 1.985, .05, OAKL, r=.008) for x in (-1.44, 0, 1.44)]
    q += [b(3.0, .035, .24, 0, .82, .12, OAKL), b(3.0, .035, .22, 0, .3, .11, OAKL)] + [b(.04, .82, .22, x, 0, .11, OAKL) for x in (-1.47, -.49, .49, 1.47)]
    q[0]["at"] = [0, rn(2.02 - 1.5), .09]
    q += [cyl(.05 + .008 * (i % 3), .62, -1.0 + .5 * (i // 4), .055, .06 + .032 * (i % 2) + .05 * (i % 4 // 2), "#d8cdb0 r0.95", turn=[0, 0, 90]) for i in range(8)]
    q += [b(.3, .05, .16, 1.0, .335, .11, "#6a4a2e r0.8"), cyl(.06, .028, .93, .385, .1, "#1a181a r0.35"), cyl(.06, .028, 1.0, .385, .13, "#7a5a20 r0.4"), cyl(.06, .028, 1.07, .385, .09, "#1d3a86 r0.4")]
    return prop(q + [hit(3.0, .85, .24, 0, 0, .12)], script=SCRIPT + "rail")


def plan_frame():
    q = [b(.62, .8, .015, 0, -.4, .0125, "#d8cba8 r0.9")] + [b(.72, .05, .04, 0, y, .02, OAKL, r=.008) for y in (-.45, .4)] + [b(.05, .9, .04, s_ * .335, -.45, .02, OAKL, r=.008) for s_ in (-1, 1)]
    return prop(q, script=SCRIPT + "plan")


def scope():
    q = [lathe([[0, 0], [.17, 0], [.16, .04], [.06, .08], [.035, .2], [.03, 1.1], [.045, 1.2], [.028, 1.3], [.028, 1.37], [0, 1.38]], 0, 0, 0, IRON_MAT, 16)]
    return prop(q + [hit(.24, 1.4, .24, 0, 0, 0)], script=SCRIPT + "scope", merge=True)


def card_stand():
    """A small desk on a post, for a card at an easy height."""
    q = [lathe([[0, 0], [.15, 0], [.14, .03], [.04, .06], [.016, .12], [.016, .98], [.03, 1.0], [0, 1.02]], 0, 0, 0, IRON_MAT, 14), b(.26, .016, .34, 0, 1.0, .0, OAKL, turn=[30, 0, 0], r=.005), b(.26, .02, .02, 0, .918, .155, OAKL)]
    return prop(q + [hit(.2, 1.0, .2, 0, 0, 0)], merge=True)


def flowers():
    """Honesty and dried grasses in a stone jar."""
    q = [lathe([[0, 0], [.05, 0], [.075, .05], [.08, .11], [.05, .18], [.055, .2], [.045, .2], [.04, .18], [0, .17]], 0, 0, 0, "#8f8778 r0.8", 16)]
    for i in range(16):
        a, l = i * 2.4, .06 + .012 * (i % 5)
        x, z, y = math.cos(a) * l * 1.6, math.sin(a) * l * 1.6, .42 + .05 * (i % 4)
        q.append(tube([[0, .16, 0], [x * .4, .3, z * .4], [x, y, z]], .0016, "#8a8052 r0.9", sides=5))
        for k in range(3):
            q.append(sph(.034, .038, .006, x * (.75 + .13 * k) + .012 * (k - 1), y - .03 - .035 * (2 - k), z * (.75 + .13 * k), "#d9d2bf r0.6" if i % 3 else "#8a5f92 r0.9", 8))
    return prop(q)


PROPS = {
    K + "pendulum": dais(),
    K + "clock": prop([hit(3.4, 4.6, .66, 0, 0, .33)], models=[glb("clock")], script=SCRIPT + "clock"),
    K + "brass": prop([], script=SCRIPT + "brass"),
    K + "rail": rail_(),
    **{f"{K}boss_{name}": prop([], models=[glb("emblems", "boss_" + name, turn=[90, 180, 0])]) for name in BOSSES},
    K + "chair": chair(), K + "kneeler": kneeler(), K + "bench": bench(), K + "bench_blue": bench(1.8, .4, True), K + "ledge": bench(1.15, .3),
    K + "screen": prop([hit(2.7, 1.95, .12, 0, 0, 0)], models=[glb("screen")]),
    K + "altar_lamp": altar([b(.5, .1, .4, 0, .955, -.04, STONE, r=.01)], [glb("maren", "maren", 0, 1.05, -.05)]),
    K + "altar_quiet": altar(),
    K + "altar_guild": altar([b(.3, .012, .2, -.3, .956, 0, "#e6dfcf r0.95")] + [lathe([[0, 0], [.06, 0], [.075, .015], [.074, .035], [.055, .06], [.028, .072], [0, .075]], -.35 + .11 * i, .968, .02 * (i % 2), "#a86a32 r0.85", 16) for i in range(2)]
        + [b(.18, .1, .13, .32, .956, 0, STONE, r=.006), cyl(.05, .012, .32, 1.056, 0, BLUE_MAT)]),
    K + "candles": prop([], script=SCRIPT + "candles"),
    K + "lamps": lamp_tree(), K + "harbor": harbor(), K + "ship": prop([], script=SCRIPT + "ship"), K + "boat_board": boat_board(),
    K + "lectern": lectern(), K + "book": prop([], script=SCRIPT + "book"), K + "sandglass": prop([], script=SCRIPT + "glass"), K + "flowers": flowers(),
    K + "booth": prop([hit(2.5, 2.35, .06, 0, 0, .03), hit(2.5, .08, .95, 0, 0, .475)] + [hit(.06, 2.35, .95, x, 0, .475) for x in (-1.22, 0, 1.22)] + [hit(1.15, .36, .42, s_ * .625, .08, .25) for s_ in (-1, 1)]
        + [b(1.08, .045, .38, s_ * .625, .44, .25, CLOTH, r=.02) for s_ in (-1, 1)], models=[glb("booth")], script=SCRIPT + "booth", merge=True,
        seats=[{"at": [s_ * .625, .485, .27], "size": [1.0, 1.2, .5]} for s_ in (-1, 1)]),
    K + "dole": cupboard(), K + "dough": dough_table(), K + "scales": scales_table(), K + "tools": tool_board(), K + "level": prop([], script=SCRIPT + "level"),
    K + "plan": plan_frame(), K + "scope": scope(), K + "card": card_stand(),
}


def place():
    a = []
    def put(id, kind, x, z, yaw=0, y=None, storey=NAVE, **k):
        a.extend(on(storey, P(f"transept_{id}", K + kind, x, z, yaw, y, **k)))
    def card(id, x, z, yaw, storey=NAVE): # The desk leans 30 degrees, so its card does too.
        put(f"{id}_stand", "card", x, z, yaw, storey=storey)
        a.append(paper(f"transept_{id}_card", x, z, yaw, 1.03, f"cathedral_transept/{id}", storey))
    # The middle of the transept
    put("pendulum", "pendulum", MID, PENDULUM)
    for i, name in enumerate(BOSSES):
        put(f"boss_{name}", f"boss_{name}", MID, LAMP - 1.99 * i, y=13.5 if i % 2 == 0 else 13.46)
    put("clock", "clock", MID, -14.84)
    for name, x, z in BRASSES:
        put(f"brass_{name}", "brass", x, z, which=name)
    for i, (x, z, yaw) in enumerate(((10.28, -3.06, 90), (14.52, -3.06, -90), (10.28, -11.02, 90), (14.52, -11.02, -90))):
        put(f"bench_{i + 1}", "bench", x, z, yaw)
    put("rail", "rail", 8.1, -12.85, 90)
    card("pendulum", 10.35, -5.35, 0)
    card("clock", 10.1, -13.7, 25)
    card("brasses", 8.45, -10.95, 90)
    # The chapels
    for i, z in enumerate(LINES):
        if i != 2: # The booth stands there.
            put(f"screen_{i + 1}", "screen", 18.45, z)
    def seats(id, z, rows=((16.95, 3), (17.85, 3)), step=.62):
        for r, (x, n) in enumerate(rows):
            for i in range(n):
                put(f"{id}_chair_{r + 1}_{i + 1}", "chair", x, z + (i - (n - 1) / 2) * step, 90)
    # Lamps
    put("lamp_altar", "altar_lamp", 19.5, LAMP, -90)
    put("lamp_candles", "candles", 19.5, LAMP, -90, candles=[[-.55, .955, -.02, .3], [.55, .955, -.02, .3]])
    put("lamps", "lamps", 18.9, .25, -90)
    put("lamp_kneeler", "kneeler", 18.5, LAMP - .1, -90)
    seats("lamp", LAMP - .25, ((16.75, 3), (17.6, 2)))
    a.append(paper("transept_lamps_note", 17.6, .845, 180, 1.12, "cathedral_transept/lamps", NAVE, standing=True))
    # Mariners
    put("harbor", "harbor", 19.3, MARINERS, -90)
    put("ship_great", "ship", 17.2, MARINERS, 0, model="tall_ship", height=2.42, ceiling=4.35, scale_up=1.05)
    put("ship_blue", "ship", 18.55, MARINERS - 1.05, 90, model="herring_boat", height=2.25, ceiling=3.75)
    put("ship_white", "ship", 18.55, MARINERS + 1.05, 0, model="rowing_boat", height=2.2, ceiling=3.75, saying="It turns a little further than the others.")
    put("boats", "boat_board", 18.3, -3.13, 180, .95)
    for i, name in enumerate(["Skua", "Patience", "Twin Sisters", "Bonny Day", "Tern", "Herring Queen", "Little Lamp", "Selkie", "Morning Wind", "Kittiwake", "Old Bet", "Homeward"]):
        a.append(carve(f"transept_boat_{i + 1}", 18.3 - (.24 if i % 2 else -.24), -3.1415, 180, 1.99 - .165 * (i // 2), name, .052, NAVE, GILT if i < 11 else "#5a4a2c r0.7 m0.4", .04, .003))
    a.append(paper("transept_mariners_card", 17.35, -3.14, 180, 1.35, "cathedral_transept/mariners", NAVE, standing=True))
    seats("mariners", MARINERS, ((16.75, 3), (17.75, 2)))
    # Quiet
    put("booth", "booth", 18.45, -7.0, 180)
    a.append(paper("transept_booth_card", 17.17, -7.35, -90, 1.5, "cathedral_transept/booth", NAVE, standing=True))
    put("quiet_altar", "altar_quiet", 19.5, QUIET - .3, -90)
    put("quiet_candles", "candles", 19.5, QUIET - .3, -90, candles=[[-.6, .955, 0, .18]])
    put("flowers", "flowers", 19.5, QUIET + .22, 0, .955)
    put("sandglass", "sandglass", 19.4, QUIET - .3, -90, .96)
    put("lectern", "lectern", 18.45, QUIET - .3, -90)
    put("book", "book", 18.45, QUIET - .3, -90, 1.045)
    put("quiet_kneeler", "kneeler", 18.2, -10.55, -90)
    for i, (x, z) in enumerate(((16.75, -9.35), (16.75, -9.98), (16.75, -10.6), (17.45, -10.6))):
        put(f"quiet_chair_{i + 1}", "chair", x, z, 90)
    # The guilds
    put("guild_altar", "altar_guild", 19.5, GUILD, -90)
    put("guild_candles", "candles", 19.5, GUILD, -90, candles=[[-.65, .955, 0, .24], [.65, .955, 0, .24]])
    put("dough", "dough", 18.4, -11.42, 180)
    put("scales", "scales", 18.7, -14.5)
    put("tools", "tools", 18.6, -14.85, 0, 1.42)
    put("level", "level", 17.95, -14.76, 0, 1.645)
    put("dole", "dole", 16.6, -14.84)
    a.append(paper("transept_dole_card", 17.25, -14.83, 0, 1.4, "cathedral_transept/dole", NAVE, standing=True))
    a.append(paper("transept_scales_card", 18.4, -14.36, 0, .864, "cathedral_transept/scales", NAVE))
    a.append(paper("transept_level_note", 17.4, -14.83, 0, 1.72, "cathedral_transept/level", NAVE, standing=True))
    seats("guild", GUILD - .1, ((16.75, 2), (17.5, 2)))
    # The gallery: how the stones were moved
    for i, (z, name) in enumerate(zip((-13.6, -12.35, -11.1, -6.7, -5.45, -4.2, -2.95), PLANS)):
        put(f"plan_{i + 1}", "plan", 8.11, z, 90, 1.6, GALLERIES, number=i + 1, title=name)
    put("ledge_1", "ledge", 8.27, -1.5, 90, storey=GALLERIES)
    put("ledge_2", "ledge", 8.27, 0.1, 90, storey=GALLERIES)
    # The bridge, with the pendulum's whole length in front of it
    put("bridge_bench", "bench_blue", MID, -14.6, 0, storey=GALLERIES)
    put("scope", "scope", 14.35, -13.55, 180, storey=GALLERIES, first=LAMP, apart=-1.99, over=MID)
    a.append(paper("transept_scope_card", 15.0, -14.83, 0, 1.5, "cathedral_transept/scope", GALLERIES, standing=True))
    b_ = carve("transept_words", 0, 0, 0, 0, "x") # Over the clock's face the case has no room, so the words are on the step.
    a.append({**b_, "at": [MID, -14.158], "y": .07, "set": {**b_["set"], "text": "ONE HOUR AT A TIME", "height": .075, "material": GILT, "depth": .004, "spacing": .12}, "storey": NAVE})
    lights = [glow("transept_lamps_light", 18.6, -.2, 1.7, .9, 4.5, storey=NAVE), glow("transept_lamp_altar_light", 19.1, LAMP, 1.6, .5, 3.5, storey=NAVE), glow("transept_mariners_light", 18.9, MARINERS, 1.5, .5, 4, storey=NAVE),
        glow("transept_quiet_light", 19.1, QUIET - .8, 1.5, .5, 3.5, storey=NAVE), glow("transept_guild_light", 19.0, GUILD, 1.5, .7, 4, storey=NAVE), glow("transept_clock_light", MID, -12.6, 3.6, .8, 5, storey=NAVE), glow("transept_pendulum_light", MID, -5.0, 2.2, .7, 5, storey=NAVE),
        glow("transept_rail_light", 9.0, -12.8, 2.3, .5, 4, storey=NAVE), glow("transept_gallery_light", 8.8, -12.4, 2.9, .6, 5, storey=GALLERIES, rep=(1, 3, 0, 5)), glow("transept_bridge_light", MID, -14.1, 2.8, .7, 5, storey=GALLERIES),
        glow("transept_boss_light", MID, -13.0, 11.4, .8, 5, storey=NAVE, rep=(1, 4, 0, 3.98))]
    return {"props": a, "lights": lights}


def view(name, level, x, z, yaw, pitch, y=1.67, **k):
    return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [view("nave", 76, 12.4, 3.0, 0, 6), view("pendulum", 76, 13.9, -3.4, 25, -14), view("clock", 76, 12.0, -10.2, -5, 8), view("clock_reading", 76, 12.4, -11, 0, 5, station="Generated/Props/TranseptClock/Station", use=True),
    view("procession", 76, 12.4, -11, 0, 5, station="Generated/Props/TranseptClock/Crank", use=True, call=["advance", .4], fov=34),
    view("rubbing", 76, 12.4, -1.2, 0, -42, station="Generated/Props/TranseptBrassMaren/Station", use=True, call=["rub_top", .62]),
    view("book", 76, 17.4, -9.3, 270, -20, station="Generated/Props/TranseptBook/Station", use=True),
    view("lamps", 76, 16.0, -1.9, 285, -4), view("mariners", 76, 15.9, -5.9, 282, 6), view("quiet", 76, 16.2, -9.6, 285, -6), view("booth", 76, 17.9, -9.9, 190, -4), view("guild", 76, 16.1, -12.2, 305, -8),
    view("brass", 76, 12.4, -1.2, 0, -42), view("rail", 76, 9.35, -12.0, 60, -8), view("bridge", 77, 11.2, -14.3, 192, -12), view("gallery", 77, 8.9, -10.4, 30, -2), view("scope", 77, 12.6, -14.1, 215, 24)]
