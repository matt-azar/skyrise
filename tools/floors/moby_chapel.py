"""The Whaleman's Chapel, on levels 55 and 56 of the Moby Dick floor. Run moby_dick.py, not this.

Lengths along the walls count from the plan. Everything against a wall has the wall at its z = 0
and faces +Z. The pews face -x, toward the pulpit.
"""
from moby_kit import *

DARK, CAP, FELT = "#3f271a r0.42", "#4a2d1d r0.4", "#5e2420 r1"
PAINT = "#b3afa3 r0.6" # Joinery, where the boards of WHITE would show through
STAIN = "#3a2418 r0.5"
GILT, BLACK, STONE = "#7a5c2c r0.45 m0.5", "#15110e r0.45", "#22201d r0.5"
SNOWY = "moby_snow"
SLATE = "#35373a r0.7"
SCRIPTS, MODELS = "moby/chapel_", "res://art/models/moby_chapel/"

# The nave
WEST, EAST, SOUTH, NORTH = -7.9, 7.9, -5.1, -14.85 # Faces of the walls
AISLE, HALF = -11.025, 0.675
ROWS, FIRST, PITCH = 8, -3.55, 1.13
LONG_N, LONG_S = 3.05, 2.40
WINDOWS = [-4.35, -1.45, 1.45, 4.35]
FRONT = -7.66 # Of the gallery


def glb(file, only, x=0, y=0, z=0, turn=None):
    return {"scene": f"{MODELS}{file}.glb", "at": [x, y, z], "only": [only], **({"turn": turn} if turn else {})}


# --- Woodwork -----------------------------------------------------------------------------------

def wainscot(long):
    n = max(2, round(long / 0.82))
    w = long / n
    q = [b(long, .17, .034, 0, 0, .017, PAINT), b(long, .02, .044, 0, .17, .022, PAINT), b(long, .78, .012, 0, .17, .006, PAINT),
         b(long, .10, .026, 0, .92, .013, PAINT), b(long, .028, .062, 0, 1.02, .031, PAINT, r=.008), b(long, .02, .04, 0, 1.0, .02, PAINT)]
    q += [b(.10, .75, .026, -long / 2 + i * w + (.05 if i == 0 else -.05 if i == n else 0), .18, .013, PAINT) for i in range(n + 1)]
    for i in range(n): # A raised field in each panel
        q.append(b(w - .22, .56, .012, -long / 2 + (i + .5) * w, .275, .013, PAINT, r=.005))
    return prop(q)


def cornice(long):
    return prop([b(long, .10, .05, 0, .10, .025, PAINT), b(long, .07, .11, 0, .20, .055, PAINT), b(long, .05, .16, 0, .27, .08, PAINT), b(long, .03, .035, 0, .05, .0175, PAINT)])


def window():
    """One tall round-headed window made of the wall's two openings, with a panel between them."""
    q = []
    low, mid, high, spring = 1.2, 3.7, 4.8, 7.1
    for side in (-1, 1):
        q.append(b(.13, spring - low, .05, side * .565, low, .025, PAINT))
        q.append(b(.035, spring - low, .075, side * .645, low, .0375, PAINT))
    band = arc(0, 0, .635, 0, 180, 16) + list(reversed(arc(0, 0, .5, 0, 180, 16)))
    q.append(prism(band, .05, 0, spring, .025, PAINT))
    rim = arc(0, 0, .665, 0, 180, 16) + list(reversed(arc(0, 0, .628, 0, 180, 16)))
    q.append(prism(rim, .075, 0, spring, .0375, PAINT))
    q.append(prism([[-.055, 0], [.055, 0], [.085, .24], [-.085, .24]], .10, 0, spring + .485, .05, PAINT)) # Keystone
    for side in (-1, 1): # What makes the opening round
        q.append(prism([[side * x, y] for x, y in arc(0, 0, .5, 0, 90, 10)] + [[side * .001, .52], [side * .52, .52], [side * .52, 0]], .24, 0, spring, -.14, PAINT))
    q += [b(1.02, mid * 0 + high - mid + .06, .06, 0, mid - .03, .0, PAINT), b(.78, .74, .025, 0, mid + .18, .035, PAINT, r=.008), b(1.0, .05, .05, 0, mid - .03, .03, PAINT), b(1.0, .05, .05, 0, high - .02, .03, PAINT)]
    q += [b(1.42, .045, .17, 0, low - .0435, .06, PAINT, r=.012), b(1.28, .09, .03, 0, low - .135, .015, PAINT)]
    for base, top in ((low, mid), (high, 7.6)):
        n = 6
        for i in range(n + 1):
            y = base + (top - base) * i / n
            q.append(b(1.0, .05 if i == 3 else .024, .05 if i == 3 else .03, 0, min(max(y - .012, base), top - .03), -.10, PAINT))
        for x in (-.17, .17):
            q.append(b(.024, top - base, .03, x, base, -.10, PAINT))
        for side in (-1, 1):
            q.append(b(.045, top - base, .05, side * .478, base, -.10, PAINT))
        q.append(b(1.0, .07, .12, 0, base - .005, -.24, SNOWY, r=.03))
        q += [sph(.34, .15, .12, -.38, base - .03, -.23, SNOWY), sph(.26, .10, .11, .42, base - .02, -.23, SNOWY)]
        for i, side in ((1, -1), (2, 1), (3, 1), (4, -1), (5, 1)): # Snow caught in the corners of panes
            q.append(b(.16, .018, .03, side * (.36 if i % 2 else .40), base + (top - base) * i / n + .014, -.125, SNOWY, r=.008))
    return prop(q)


def gallery_front():
    long, n = 15.8, 14
    w = long / n
    q = [b(long, .10, .10, 0, 3.62, -.02, PAINT), b(long, .07, .16, 0, 3.72, 0, PAINT), b(long, .05, .22, 0, 3.79, .02, PAINT, r=.012), b(long, .30, .03, 0, 3.84, .0, PAINT),
         b(long, .03, .07, 0, 4.13, .02, PAINT), b(long, .98, .02, 0, 4.16, .0, PAINT), b(long, .06, .13, 0, 5.16, -.02, CAP, r=.016), b(long, .05, .08, 0, 5.11, .0, PAINT)]
    q += [b(.12, .95, .025, -long / 2 + i * w + (.06 if i == 0 else -.06 if i == n else 0), 4.16, .02, PAINT) for i in range(n + 1) if i in (0, 1, 2, 12, 13, 14)]
    q += [b(w - .24, .68, .014, -long / 2 + (i + .5) * w, 4.29, .015, PAINT, r=.006) for i in (0, 1, 12, 13)]
    q += [b(w * 10 - .12, .07, .025, 0, 4.17, .02, PAINT), b(w * 10 - .12, .07, .025, 0, 5.04, .02, PAINT)] # One long panel for the words
    q += [b(long, .55, .03, 0, 3.62, -.09, PAINT), b(.16, .20, .14, 0, 3.60, .03, PAINT)]
    return prop(q, script=SCRIPTS + "front")


def tie_beam():
    long = 9.74
    q = [b(.22, .26, long, 0, 0, 0, BEAM), b(.26, .03, long, 0, .26, 0, BEAM)]
    for side in (-1, 1):
        curve = [[0, 0], [0, -1.15]] + [[.92 - .84 * math.cos(math.radians(a)), -1.10 + 1.02 * math.sin(math.radians(a))] for a in range(0, 91, 15)] + [[1.1, 0]]
        low = min(p[1] for p in curve)
        pts = [[p[0], p[1] - low] for p in curve]
        q.append(prism(pts, .13, 0, low + .01, side * long / 2, BEAM, turn=[0, 90 if side > 0 else -90, 0]))
        q.append(b(.20, .16, .10, 0, -1.28, side * (long / 2 - .05), BEAM))
    return prop(q)


def column():
    return prop([lathe([[0, 0], [.17, 0], [.17, .10], [.135, .13], [.15, .17], [.125, .21], [.112, .26], [.115, 1.5], [.098, 3.30], [.12, 3.33], [.12, 3.36], [.10, 3.39], [.13, 3.47], [.155, 3.50], [0, 3.50]], 0, 0, 0, PAINT, 20),
                 b(.36, .13, .36, 0, 3.50, 0, PAINT), b(.40, .06, .30, 0, 3.60, 0, PAINT), hit(.25, 3.6, .25, 0, 0, 0)], merge=True)


def casing(w, h):
    """Around a door, from the wall's face."""
    q = [b(.13, h, .035, side * (w / 2 + .065), 0, .0175, PAINT) for side in (-1, 1)] + [b(.03, h, .055, side * (w / 2 + .135), 0, .0275, PAINT) for side in (-1, 1)]
    return prop(q + [b(w + .30, .17, .04, 0, h, .02, PAINT), b(w + .36, .035, .09, 0, h + .17, .045, PAINT, r=.008), b(w + .32, .03, .06, 0, h + .14, .03, PAINT)])


def band(long): # Hides where the storeys' walls meet
    return prop([b(long, .15, .035, 0, 4.12, .0175, PAINT), b(long, .025, .06, 0, 4.27, .03, PAINT), b(long, .02, .05, 0, 4.10, .025, PAINT)])


# --- Pews ---------------------------------------------------------------------------------------

def pew_back(long, items):
    q = [s(long, .94, .034, 0, .03, -.50, BEAM), b(long, .035, .078, 0, .97, -.505, CAP, r=.014)]
    n = 4 if long > 2.7 else 3
    w = long / n
    for i in range(n): # Panels, seen from behind
        q.append(b(w - .16, .52, .012, -long / 2 + (i + .5) * w, .17, -.522, STAIN))
        q.append(b(w - .16, .34, .012, -long / 2 + (i + .5) * w, .54, -.478, STAIN))
    q += [b(long - .12, .022, .15, 0, .78, -.592, DARK), b(long - .12, .035, .014, 0, .785, -.664, DARK), b(long - .12, .05, .02, 0, .73, -.53, DARK)]
    if items:
        q += [b(.135, .026, .19, -.22, .803, -.588, "#33201a r0.7", turn=[0, 96, 0]), b(.128, .02, .184, -.22, .806, -.588, "#cfc19a r0.95", turn=[0, 96, 0]), b(.13, .026, .185, -.24, .829, -.586, "#402a1c r0.7", turn=[0, 81, 0]),
              b(.14, .185, .003, .24, .80, -.548, PAPER, turn=[-14, 0, 0]), b(.09, .003, .003, .24, .93, -.561, "#4a4038 r1", turn=[-14, 0, 0]), b(.10, .003, .003, .24, .90, -.565, "#4a4038 r1", turn=[-14, 0, 0]), b(.08, .003, .003, .24, .87, -.572, "#4a4038 r1", turn=[-14, 0, 0])]
        for side in (-1, 1): # More books, further along
            q.append(b(.125, .026, .18, side * (long / 2 - .35), .803, -.59, ["#33201a r0.7", "#4a2620 r0.7"][side > 0], turn=[0, 90 + side * 7, 0]))
    return q


def pew(long, seats, aisle, items=True):
    """A pew with its sitters facing +Z. The aisle, and the door this leaves out, are on the side given."""
    q = pew_back(long, items)
    # People are wider than the doors were, so the solid parts stop a little short of what is seen.
    q += [b(long, .04, .43, 0, .425, -.245, STAIN, r=.012), hit(long, .46, .40, 0, 0, -.27), b(long, .33, .022, 0, .09, -.09, BEAM), b(long - .06, .05, .024, 0, .375, -.05, DARK)]
    q += [b(long - .1, .012, .36, 0, .461, -.25, "#4b2f2a r1")] # A strip of carpet
    near, far = aisle * (long / 2 - .02), -aisle * (long / 2 - .02)
    q += [b(.04, .97, .55, near, 0, -.262, BEAM), hit(.04, 1.0, .42, near, 0, -.28), b(.075, .035, .60, near, .97, -.262, CAP, r=.014), b(.012, .66, .36, near + aisle * .022, .16, -.262, STAIN), b(.055, 1.03, .05, near, 0, -.012, DARK), lathe([[0, 0], [.022, 0], [.03, .025], [.018, .05], [0, .058]], near, 1.03, -.012, DARK, 8)]
    q += [s(.04, .97, 1.13, far, 0, .035, BEAM), b(.075, .035, 1.13, far, .97, .035, CAP, r=.014)]
    step = .58
    return prop(q, seats=[{"at": [rn((i - (seats - 1) / 2) * step), .465, -.24], "size": [.56, 1.0, .5]} for i in range(seats)])


def block(long, seats, aisle):
    """All the pews on one side of the aisle as one prop, which draws them as one mesh. The origin is the front pew's."""
    boxes, places = pew_front(long, aisle)["boxes"], []
    boxes = [{**q, "at": [q["at"][0], q["at"][1], rn(q["at"][2] + PITCH)]} for q in boxes]
    for i in range(ROWS):
        one = pew(long, seats, aisle, i < ROWS - 1)
        back = lambda at: [at[0], at[1], rn(at[2] - i * PITCH)]
        boxes += [{**q, "at": back(q["at"])} for q in one["boxes"]]
        places += [{**q, "at": back(q["at"])} for q in one["seats"]]
    return prop(boxes, seats=places)


def pew_front(long, aisle):
    near = aisle * (long / 2 - .02)
    return prop(pew_back(long, True) + [s(.06, 1.03, .07, near, 0, -.49, DARK), lathe([[0, 0], [.022, 0], [.03, .025], [.018, .05], [0, .058]], near, 1.03, -.49, DARK, 12), s(.06, 1.0, .07, -near, 0, -.49, DARK)])


# --- Things -------------------------------------------------------------------------------------

def frame(w, h, mats):
    """A picture frame around w by h, from the middle, with steps of (width, depth, paint)."""
    q, off = [], 0
    for wide, deep, paint in mats:
        W, H = w + 2 * off, h + 2 * off
        q += [b(W + 2 * wide, wide, deep, 0, H / 2, deep / 2, paint), b(W + 2 * wide, wide, deep, 0, -H / 2 - wide, deep / 2, paint)]
        q += [b(wide, H, deep, side * (W / 2 + wide / 2), -H / 2, deep / 2, paint) for side in (-1, 1)]
        off += wide
    return q


def tablet(name):
    return prop([b(.92, 1.21, .045, 0, -.605, .0225, STONE), b(.98, .035, .075, 0, .605, .0375, STONE), b(.96, .03, .065, 0, -.635, .0325, STONE)], script=SCRIPTS + name, merge=True)


def stove():
    q = [b(1.75, .035, 1.35, .22, 0, .05, SLATE), b(1.79, .03, 1.39, .22, 0, .05, BLACK)]
    q += [b(.03, .36, .88, side * .205, .27, 0, IRON) for side in (-1, 1)] + [b(.46, .03, .94, 0, .245, 0, IRON), b(.50, .03, .98, 0, .62, 0, IRON, r=.01), b(.46, .36, .03, 0, .27, -.44, IRON)]
    q += [b(.10, .36, .03, -.175, .27, .45, IRON), b(.10, .36, .03, .18, .27, .45, IRON), b(.27, .085, .03, 0, .54, .45, IRON), b(.27, .035, .03, 0, .27, .45, IRON)]
    q += [b(.22, .018, .22, 0, .645, .12, IRON, r=.004), b(.34, .02, .16, 0, .235, .53, IRON), b(.36, .012, .012, 0, .255, .605, IRON)] # Lid and hearth
    q += [b(.012, .24, .60, side * .223, .33, 0, IRON, r=.004) for side in (-1, 1)] + [b(.016, .16, .40, side * .226, .37, 0, "#2f3133 r0.5 m0.6", r=.004) for side in (-1, 1)]
    q += [lathe([[0, 0], [.035, 0], [.028, .03], [.018, .12], [.032, .22], [0, .22]], x, .03, z, IRON, 10) for x in (-.17, .17) for z in (-.36, .36)]
    q += [cyl(.15, 3.3, 0, .64, -.25, IRON), lathe([[.075, 0], [.10, 0], [.10, .04], [.075, .04]], 0, .64, -.25, IRON), lathe([[.075, 0], [.095, 0], [.095, .05], [.075, .05]], 0, 2.05, -.25, IRON), b(.012, .012, .24, 0, 2.6, -.40, IRON), lathe([[.0, 0], [.17, 0], [.17, .02], [0, .02]], 0, 3.87, -.25, IRON)]
    # A kettle, and the wood
    q += [lathe([[0, 0], [.085, 0], [.095, .03], [.085, .10], [.04, .135], [.012, .14], [.014, .16], [0, .165]], -.10, .65, -.10, PEWTER, 18), tube([[-.17, .69, -.10], [-.215, .72, -.10], [-.235, .77, -.10]], .011, PEWTER), tube([[-.02, .74, -.10], [-.03, .85, -.10], [-.10, .875, -.10], [-.17, .85, -.10], [-.18, .74, -.10]], .006, IRON)]
    q += [b(.44, .02, .46, .62, .035, .10, OAK)] + [b(.022, .30, .46, .62 + side * .21, .035, .10, TIMBER) for side in (-1, 1)] + [b(.44, .30, .022, .62, .035, .10 + side * .22, TIMBER) for side in (-1, 1)]
    q += [cyl(d, .38, .62 + x, y, .29, m, turn=[-90, 0, 0]) for d, x, y, m in ((.09, -.14, .11, PINE), (.10, -.03, .11, "#6b5238 r1"), (.09, .09, .11, PINE), (.08, -.08, .19, "#5d4732 r1"), (.10, .05, .20, PINE), (.09, .14, .27, "#6b5238 r1"), (.08, -.02, .29, PINE), (.09, -.13, .28, "#5d4732 r1"))]
    q += [tube([[-.36, .04, .46], [-.34, .62, .08]], .008, IRON), b(.10, .012, .14, -.365, .035, .50, IRON)] # Shovel
    return prop(q + [hit(.50, .66, .96, 0, 0, 0), hit(.46, .36, .48, .62, 0, .10), hit(.16, 2.2, .16, 0, .6, -.25)], script=SCRIPTS + "stove")


def organ():
    W = 1.34
    q = [s(W, .60, .36, 0, .02, -.17, DARK), b(W + .06, .05, .42, 0, 0, -.16, DARK), s(W, .60, .36, 0, .86, -.15, DARK), b(W + .07, .035, .46, 0, 1.46, -.13, CAP, r=.012), b(W + .03, .03, .41, 0, 1.43, -.14, DARK)]
    q += [s(1.12, .075, .36, 0, .645, .13, DARK, r=.008), b(.90, .015, .16, 0, .72, .205, BLACK), b(W, .17, .30, 0, .62, -.17, DARK)]
    q += [b(.12, .11, .32, side * .50, .70, .145, DARK, r=.02) for side in (-1, 1)] + [lathe([[0, 0], [.045, 0], [.045, .03], [.028, .06], [.036, .30], [.028, .50], [.045, .56], [.045, .62], [0, .62]], side * .50, .02, .24, DARK, 14, solid=True) for side in (-1, 1)]
    q += [b(.90, .19, .02, 0, .745, .085, "#3a1b12 r0.4"), b(.88, .012, .02, 0, .93, .094, GILT)]
    # Fretwork over red cloth, either side of the hymn desk
    for side in (-1, 1):
        q += [b(.34, .38, .008, side * .44, .99, .033, FELT)] + [b(.012, .38, .012, side * .44 + x, .99, .040, DARK) for x in (-.13, -.065, 0, .065, .13)] + [b(.34, .012, .012, side * .44, y, .041, DARK) for y in (1.08, 1.18, 1.28)]
        q += [b(.03, .42, .025, side * .44 + x, .97, .045, DARK) for x in (-.18, .18)] + [b(.39, .03, .025, side * .44, y, .045, DARK) for y in (.96, 1.37)]
        q += [b(.12, .018, .13, side * .60, .955, .09, DARK, r=.006), prism([[0, 0], [.10, .10], [0, .10]], .02, side * .60, .855, .03, DARK, turn=[0, -90, 0])]
    q += [b(.46, .36, .012, 0, .975, .045, DARK), b(.50, .02, .06, 0, .965, .085, DARK, r=.005), b(.42, .31, .012, 0, .985, .058, "#33201a r0.7")]
    q += [b(.195, .29, .006, .108, .993, .066, "#ddd2b8 r0.95")] # The tune. The words are a document beside it
    for i in range(5):
        y = 1.03 + i * .052
        q += [b(.165, .0012, .001, .108, y + j * .006, .0695, "#3a322c r1") for j in range(5)]
        q += [b(.007, .005, .001, .036 + j * .0215, y + [.003, .009, .015, .012, .018, .009, .006][(j + i * 3) % 7], .0698, "#1d1816 r1") for j in range(7)]
        q += [b(.0012, .018, .001, .039 + j * .0215, y + [.005, .011, .017, .014, .020, .011, .008][(j + i * 3) % 7], .0698, "#1d1816 r1") for j in range(7)]
    q += [b(.56, .26, .01, 0, .05, .012, BLACK)]
    return prop(q, script=SCRIPTS + "organ")


def stool(): # Its sitter faces +Z
    return prop([lathe([[0, 0], [.17, 0], [.18, .02], [.185, .05], [.16, .075], [0, .085]], 0, .42, 0, FELT, 20), cyl(.34, .03, 0, .395, 0, DARK), lathe([[.0, 0], [.035, 0], [.045, .05], [.025, .12], [.03, .30], [0, .30]], 0, .10, 0, DARK, 14)]
                + [tube([[0, .14, 0], [.12 * math.cos(a), .10, .12 * math.sin(a)], [.19 * math.cos(a), .012, .19 * math.sin(a)]], .016, DARK) for a in (.78, 2.36, 3.93, 5.5)] + [hit(.32, .46, .32, 0, 0, 0)],
                seats=[{"at": [0, .50, 0], "size": [.42, .8, .42]}])


def bench(long, seats, back=True, books=False):
    q = [s(long, .04, .38, 0, .425, .20, TIMBER, r=.01)] + [b(.05, .425, .34, x, 0, .20, BEAM) for x in ([-long / 2 + .12, long / 2 - .12] + ([0] if long > 2 else []))] + [b(long - .2, .09, .025, 0, .33, .34, BEAM)]
    if back:
        q += [b(long, .11, .024, 0, y, .025, TIMBER, r=.006) for y in (.62, .80)] + [b(.045, .92, .04, side * (long / 2 - .1), 0, .03, BEAM) for side in (-1, 1)]
    if books:
        q += [b(.13, .026, .185, x, .465, .15, m, turn=[0, t, 0]) for x, m, t in ((-long / 2 + .16, "#33201a r0.7", 12), (long / 2 - .18, "#4a2620 r0.7", -20))]
    return prop(q, seats=[{"at": [rn((i - (seats - 1) / 2) * .62), .465, .2], "size": [.58, .95, .44]} for i in range(seats)])


def cupboard():
    q = [s(.07, 1.70, .34, side * .295, 0, .17, PAINT) for side in (-1, 1)] + [s(.52, .18, .34, 0, 0, .17, PAINT), b(.52, .16, .34, 0, 1.54, .17, PAINT), s(.66, 1.70, .02, 0, 0, .01, TIMBER), b(.74, .05, .42, 0, 1.70, .19, PAINT, r=.01), b(.52, .02, .30, 0, .98, .17, TIMBER)]
    q += [cyl(.022, 1.22, -.17, .30, .20, PINE, turn=[0, 0, 3]), b(.17, .20, .06, -.165, .19, .20, "#a08a4c r1", r=.02), cyl(.19, .20, .10, .18, .18, "#6d6a62 r0.5 m0.6"), b(.24, .03, .15, .10, .38, .18, "#7a7468 r1", turn=[0, 15, 0])]
    q += [b(.16, .07, .11, .13, 1.0, .20, OAK)] + [cyl(.02, h, .08 + i * .024, 1.05, .19 + (i % 2) * .03, "#d9cfae r0.6", turn=[i * 5 - 8, 0, 12 - i * 7]) for i, h in enumerate((.05, .07, .04, .06, .05))]
    q += [lathe([[0, 0], [.038, 0], [.04, .10], [.014, .15], [.013, .19], [.017, .195], [0, .20]], -.17, 1.0, .19, "#1f2b1c r0.12", 14)]
    return prop(q, script=SCRIPTS + "cupboard")


PULPIT_HITS = [hit(1.9, 2.3, 1.5, 0, 0, .75), hit(1.5, 2.3, .6, 0, 0, 1.75), hit(2.1, .2, 2.3, 0, 2.1, 1.15), hit(.10, 1.1, 1.75, -1.08, 2.3, .87), hit(.10, 1.1, 1.75, 1.08, 2.3, .87),
    {**hit(.10, 1.1, .95, -.80, 2.3, 1.98), "turn": [0, 52, 0]}, {**hit(.10, 1.1, .95, .80, 2.3, 1.98), "turn": [0, -52, 0]}, hit(1.1, 1.1, .12, 0, 2.3, 2.32)]

PROPS = {
    "moby_chapel_wainscot_long": wainscot(15.8), "moby_chapel_wainscot_west_n": wainscot(2.7), "moby_chapel_wainscot_west_s": wainscot(4.7),
    "moby_chapel_wainscot_east_n": wainscot(5.26), "moby_chapel_wainscot_east_s": wainscot(2.94),
    "moby_chapel_cornice_long": cornice(15.8), "moby_chapel_cornice_side": cornice(9.74),
    "moby_chapel_casing": casing(1.2, 2.3), "moby_chapel_casing_small": casing(.95, 2.1), "moby_chapel_band_north": band(15.8), "moby_chapel_band_side": band(7.15), "moby_chapel_band_west_n": band(1.42), "moby_chapel_band_west_s": band(.98),
    "moby_chapel_corner": prop([b(.17, 8.9, .17, 0, 0, 0, PAINT), b(.21, .22, .21, 0, 0, 0, PAINT), b(.20, .03, .20, 0, .22, 0, PAINT)]),
    "moby_chapel_window": window(), "moby_chapel_gallery_front": gallery_front(), "moby_chapel_beam": tie_beam(), "moby_chapel_column": column(),
    "moby_chapel_snow": prop(script=SCRIPTS + "snow"), "moby_chapel_prints": prop(script=SCRIPTS + "prints"),
    "moby_chapel_pulpit": prop(PULPIT_HITS, models=[glb("pulpit", "pulpit")], script=SCRIPTS + "pulpit"),
    "moby_chapel_bible": prop(script=SCRIPTS + "bible"),
    "moby_chapel_painting": prop(frame(4.4, 2.98, [(.035, .05, GILT), (.10, .075, "#33190f r0.4"), (.03, .09, GILT)]) + [b(4.5, 3.05, .012, 0, -1.525, .008, BLACK)], script=SCRIPTS + "painting"),
    "moby_chapel_benches_north": block(LONG_N, 5, 1), "moby_chapel_benches_south": block(LONG_S, 4, -1),
    "moby_chapel_pews": prop(script=SCRIPTS + "pews"),
    "moby_chapel_tablet": tablet("tablet"), "moby_chapel_blank_tablet": tablet("blank_tablet"),
    "moby_chapel_board": prop([b(.46, .72, .03, 0, -.40, .015, DARK), b(.50, .05, .07, 0, .32, .035, CAP, r=.01), b(.50, .11, .09, 0, -.47, .045, DARK, r=.01)] + [b(.40, .014, .022, 0, y, .034, CAP) for y in (.03, -.14, -.31)]
        + [b(.40, .012, .02, 0, y, .034, CAP) for y in (.265,)] + [b(.09, .10, .004, -.14 + i * .045, -.41, .06 + .006 * (i % 3), "#d3c8aa r0.85", turn=[0, 0, i * 2 - 5]) for i in range(6)], script=SCRIPTS + "board"),
    "moby_chapel_sconce": prop([lathe([[0, 0], [.045, .004], [.052, .018], [.048, .018], [.04, .008], [0, .006]], 0, -.012, 0, PEWTER, 18), cyl(.023, .088, 0, 0, 0, "#cdc09a r0.6"), lathe([[.012, 0], [.017, 0], [.017, .03], [.012, .03]], 0, 0, 0, PEWTER, 12),
        b(.13, .27, .006, 0, -.06, -.094, PEWTER, r=.002), lathe([[0, 0], [.065, 0], [.065, .006], [0, .006]], 0, .21, -.094, PEWTER, 24, turn=[90, 0, 0]), tube([[0, -.05, -.092], [0, -.055, -.04], [0, -.012, 0]], .006, PEWTER)], script=SCRIPTS + "lamp"),
    "moby_chapel_lamp": prop([lathe([[0, 0], [.05, 0], [.052, .008], [.022, .02], [.014, .035], [.034, .05], [.04, .068], [.03, .084], [.01, .09], [.01, .098], [0, .098]], 0, 0, 0, BRASS, 24), tube([[.036, .072, 0], [.062, .07, 0], [.066, .045, 0], [.045, .026, 0], [.02, .02, 0]], .0035, BRASS)], script=SCRIPTS + "lamp"),
    "moby_chapel_candle": prop([lathe([[0, 0], [.045, 0], [.048, .008], [.012, .012], [.011, .035], [0, .035]], 0, 0, 0, BRASS, 20), cyl(.021, .065, 0, .03, 0, "#cdc09a r0.6")], script=SCRIPTS + "lamp"),
    "moby_chapel_stove": stove(),
    "moby_chapel_pipe": prop([cyl(.15, 4.98, 0, 0, 0, IRON), lathe([[0, 0], [.17, 0], [.17, .02], [0, .02]], 0, 0, 0, IRON)] + [lathe([[.075, 0], [.092, 0], [.092, .05], [.075, .05]], 0, y, 0, IRON) for y in (1.4, 2.8, 4.2)] + [lathe([[0, 0], [.17, 0], [.17, .02], [0, .02]], 0, 4.95, 0, IRON), hit(.16, 2.4, .16, 0, 0, 0)]),
    "moby_chapel_box": prop([s(.30, .24, .22, 0, .74, 0, "#33402f r0.6", r=.008), b(.32, .02, .24, 0, .965, 0, "#2a3527 r0.6", r=.006), b(.07, .003, .008, 0, .984, 0, BLACK), b(.05, .06, .012, 0, .85, .113, BRASS, r=.004), cyl(.012, .006, 0, .872, .118, BLACK, turn=[90, 0, 0]),
        s(.09, .72, .09, 0, .02, 0, DARK), b(.32, .05, .26, 0, 0, 0, DARK, r=.012), b(.22, .03, .18, 0, .71, 0, DARK)] + [b(.34, .022, .006, 0, y, .112, "#1f241c r0.5 m0.5") for y in (.76, .92)], script=SCRIPTS + "box"),
    "moby_chapel_table": prop([s(.95, .03, .46, 0, .72, 0, TIMBER, r=.006), b(.85, .08, .36, 0, .64, 0, BEAM)] + [b(.05, .72, .05, x, 0, z, BEAM) for x in (-.40, .40) for z in (-.17, .17)] + [b(.80, .02, .32, 0, .16, 0, TIMBER)] + [b(.14, .028, .19, -.22, .18 + i * .029, 0, m, turn=[0, t, 0]) for i, (m, t) in enumerate((("#33201a r0.7", 3), ("#4a2620 r0.7", -8), ("#33201a r0.7", 6), ("#3c3a2c r0.7", -2)))]),
    "moby_chapel_basket": prop([lathe([[0, 0], [.13, 0], [.155, .05], [.175, .13], [.182, .135], [.182, .15], [.168, .15], [.162, .13], [.14, .05], [.12, .015], [0, .015]], 0, 0, 0, "#8a6b40 r0.95", 22)] + [lathe([[.142 + i * .008, 0], [.152 + i * .009, .006], [.142 + i * .008, .012]], 0, .02 + i * .028, 0, "#73572f r0.95", 22) for i in range(5)]
        + [tube([[-.17, .14, 0], [-.15, .26, 0], [-.07, .335, 0], [.07, .335, 0], [.15, .26, 0], [.17, .14, 0]], .009, "#73572f r0.95"), sph(.26, .10, .26, 0, .03, 0, "#5b5f66 r1")], script=SCRIPTS + "basket"),
    "moby_chapel_settle": bench(1.35, 2), "moby_chapel_choir": bench(2.4, 3, books=True), "moby_chapel_organ": organ(), "moby_chapel_stool": stool(),
    "moby_chapel_coat": prop([b(1.05, .10, .022, .31, 1.70, .011, DARK, r=.006)] + [cyl(.02, .07, x, 1.745, .0, DARK, turn=[90, 0, 0]) for x in (0, .31, .62)]
        + [cyl(.62, .002, -.02, .001, .24, "#2b2019 r0.06"), cyl(.36, .0025, .24, .001, .36, "#2b2019 r0.06"), cyl(.30, .002, .64, .001, .22, "#2b2019 r0.06")],
        models=[glb("things", "coat", 0, 1.75, .02), glb("things", "hat", .62, 1.70, .05), glb("things", "overshoes", -.42, .002, .24, [0, 12, 0])], script=SCRIPTS + "coat"),
    "moby_chapel_mason": prop([s(.62, .03, .34, 0, .62, 0, PINE)] + [b(.035, .66, .035, x, 0, z, PINE, turn=[-z * 45, 0, x * 18]) for x in (-.24, .24) for z in (-.13, .13)] + [b(.46, .03, .02, 0, .26, 0, PINE)]
        + [cyl(.085, .13, -.17, .735, -.02, OAK, turn=[0, 0, 90]), cyl(.026, .20, -.20, .69, .05, PINE, turn=[84, 30, 0]), cyl(.014, .19, .06, .665, -.10, IRON, turn=[0, 40, 90]), cyl(.012, .16, .10, .662, -.05, IRON, turn=[0, 60, 90]), b(.10, .02, .06, .20, .65, .09, "#b9b7b0 r0.9", turn=[0, 25, 0])]
        + [b(.02 + .012 * (i % 3), .010, .018, (i * .137) % .7 - .35, .001, .10 + (i * .071) % .26, "#b9b7b0 r0.9", turn=[0, i * 47, 0]) for i in range(14)] + [cyl(.42, .0025, .05, .001, .2, "#a8a69e r1")]),
    "moby_chapel_ship": prop(script=SCRIPTS + "model_ship"), "moby_chapel_rope": prop(script=SCRIPTS + "bell_rope"), "moby_chapel_cupboard": cupboard(),
    "moby_chapel_matting": prop([b(8.9, .006, .74, 0, 0, 0, "#6d5f46 r1", r=.003), b(8.9, .007, .05, 0, 0, -.33, FELT), b(8.9, .007, .05, 0, 0, .33, FELT)]),
}


def doc(id, text, x, z, y, yaw=0, **k): return P(id, "document", x, z, yaw, y, text=f"moby_chapel/{text}", **k)


def place():
    C = "moby_chapel_"
    nave = [
        P("chapel_wainscot_n", C + "wainscot_long", 0, NORTH), P("chapel_wainscot_s", C + "wainscot_long", 0, SOUTH, 180),
        P("chapel_wainscot_wn", C + "wainscot_west_n", WEST, -13.5, 90), P("chapel_wainscot_ws", C + "wainscot_west_s", WEST, -7.45, 90),
        P("chapel_wainscot_en", C + "wainscot_east_n", EAST, -12.22, -90), P("chapel_wainscot_es", C + "wainscot_east_s", EAST, -6.57, -90),
        P("chapel_cornice_n", C + "cornice_long", 0, NORTH, y=8.87), P("chapel_cornice_s", C + "cornice_long", 0, SOUTH, 180, y=8.87),
        P("chapel_cornice_w", C + "cornice_side", WEST, -9.975, 90, y=8.87), P("chapel_cornice_e", C + "cornice_side", EAST, -9.975, -90, y=8.87),
        P("chapel_band_n", C + "band_north", 0, NORTH), P("chapel_band_wn", C + "band_west_n", WEST, -14.10, 90), P("chapel_band_ws", C + "band_west_s", WEST, -8.16, 90), P("chapel_band_e", C + "band_side", EAST, -11.27, -90),
        P("chapel_corner_w", C + "corner", WEST + .04, NORTH + .04), P("chapel_corner_e", C + "corner", EAST - .04, NORTH + .04), P("chapel_casing", C + "casing", EAST, -8.8, -90),
        P("chapel_front", C + "gallery_front", 0, FRONT, 180),
        *[P(f"chapel_window_{i + 1}", C + "window", x, NORTH) for i, x in enumerate(WINDOWS)],
        *[P(f"chapel_beam_{i + 1}", C + "beam", x, -9.975, y=8.55) for i, x in enumerate((-5.8, -2.9, 0, 2.9, 5.8))],
        *[P(f"chapel_column_{i + 1}", C + "column", x, -7.52) for i, x in enumerate((-5.9, -2.0, 2.0, 5.9))],
        P("chapel_snow", C + "snow", 0, -15.95, y=0), P("chapel_prints", C + "prints", 0, 0), P("chapel_matting", C + "matting", .2, AISLE),
        # The pulpit, and what goes with it
        P("chapel_pulpit", C + "pulpit", WEST, AISLE, 90), P("chapel_bible", C + "bible", WEST + 2.40, AISLE, 90, y=3.41),
        P("chapel_pulpit_lamp", C + "lamp", WEST + 1.98, AISLE + .58, y=3.297, light=1.1, reach=5.5),
        P("chapel_painting", C + "painting", WEST, AISLE, 90, y=5.25),
        P("chapel_board", C + "board", WEST, -12.62, 90, y=2.05),
        # Pews
        P("chapel_benches_n", C + "benches_north", FIRST, AISLE - HALF - LONG_N / 2, -90), P("chapel_benches_s", C + "benches_south", FIRST, AISLE + HALF + LONG_S / 2, -90),
        P("chapel_pews", C + "pews", FIRST, AISLE, -90, long_left=LONG_N, long_right=LONG_S, rows=ROWS, pitch=PITCH, half=HALF),
        # Tablets
        *[P(f"chapel_tablet_{who}", C + "tablet", x, z, yaw, y=2.06, who=who) for who, x, z, yaw in (("talbot", WEST, -13.42, 90), ("eliza", WEST, -14.36, 90), ("hardy", WEST, -8.85, 90), ("rachel", WEST, -7.65, 90), ("starbuck", WEST, -6.45, 90),
            ("radney", -5.2, SOUTH, 180), ("macey", -4.0, SOUTH, 180), ("delight", 3.9, SOUTH, 180), ("essex", 5.1, SOUTH, 180), ("union", EAST, -13.4, -90))],
        P("chapel_tablet_blank", C + "blank_tablet", 6.4, SOUTH, 180, y=2.06, who="blank"),
        P("chapel_mason", C + "mason", 7.42, -5.42, 180), doc("chapel_mason_bill", "mason", 7.28, -5.40, .652, 168),
        # By the door
        P("chapel_box", C + "box", 7.68, -10.35, -90), doc("chapel_box_card", "box", 7.885, -10.35, 1.35, -90, standing=True),
        P("chapel_table", C + "table", 7.58, -11.65, -90), P("chapel_basket", C + "basket", 7.58, -11.85, -90, y=.75), doc("chapel_widow_note", "widow", 7.55, -11.36, .752, -82),
        doc("chapel_order_card", "order", 7.885, -9.86, 1.62, -90, standing=True), P("chapel_settle", C + "settle", EAST - .06, -7.1, -90),
        # The south aisle
        P("chapel_coat", C + "coat", -6.5, SOUTH - .04, 180), P("chapel_stove", C + "stove", 1.0, -5.70, 180),
        # Lights to light
        *[P(f"chapel_sconce_n{i + 1}", C + "sconce", x, NORTH + .10, y=2.1) for i, x in enumerate((-2.9, 0, 2.9))],
        *[P(f"chapel_sconce_s{i + 1}", C + "sconce", x, SOUTH - .10, 180, y=2.0, lit=i != 1) for i, x in enumerate((-2.9, 2.6))],
        *[P(f"chapel_sconce_c{i + 1}", C + "sconce", x, -7.52 - .205, 180, y=2.0) for i, x in enumerate((-5.9, -2.0, 2.0, 5.9))],
        P("chapel_ship", C + "ship", 0, -9.3, y=8.55),
    ]
    up = [
        P("chapel_loft_casing", C + "casing_small", EAST, -6.3, -90),
        P("chapel_organ", C + "organ", 0, -7.02), P("chapel_stool", C + "stool", 0, -6.28, 180),
        P("chapel_organ_candle_w", C + "candle", -.60, -6.94, y=.975, thing="candle"), P("chapel_organ_candle_e", C + "candle", .60, -6.94, y=.975, thing="candle"),
        doc("chapel_organ_hymn", "hymn", -.105, -7.02 + .069, 1.142, standing=True),
        P("chapel_choir_w", C + "choir", -3.8, SOUTH - .02, 180), P("chapel_choir_e", C + "choir", 4.3, SOUTH - .02, 180),
        P("chapel_pipe", C + "pipe", 1.0, -5.45), P("chapel_rope", C + "rope", -6.2, -5.75),
        P("chapel_cupboard", C + "cupboard", WEST, -6.75, 90), doc("chapel_sexton_rules", "sexton", WEST + .024, -6.70, 1.27, 90, standing=True),
        *[P(f"chapel_sconce_g{i + 1}", C + "sconce", x, SOUTH - .10, 180, y=1.75) for i, x in enumerate((-1.6, 2.4))],
        P("chapel_wainscot_g", C + "wainscot_long", 0, SOUTH, 180),
    ]
    SNOWLIGHT = "#b9cbe2"
    def G(id, x, z, y, e, r, c=OIL): return Lt(id, x, z, y, (.2, .2), e, r, c, panel=False)
    lights = on(WHARF,
        *[G(f"chapel_snow_low_{i + 1}", x, -14.2, 2.7, .55, 5.5, SNOWLIGHT) for i, x in enumerate(WINDOWS)], *[G(f"chapel_snow_high_{i + 1}", x, -13.9, 6.4, .7, 7.5, SNOWLIGHT) for i, x in enumerate(WINDOWS)],
        G("chapel_glow_pulpit", -5.0, -11.0, 4.7, .9, 5.5), G("chapel_glow_aisle", -.5, -10.2, 3.4, .45, 5.5),
        G("chapel_glow_under_w", -4.4, -6.5, 2.7, .8, 5), G("chapel_glow_under_m", 1.0, -6.5, 2.7, .7, 5), G("chapel_glow_under_e", 5.2, -6.5, 2.7, .8, 5), G("chapel_glow_door", 6.6, -10.6, 2.9, .8, 5),
    ) + on(ALOFT, G("chapel_glow_gallery_w", -3.8, -6.1, 2.4, .7, 5.5), G("chapel_glow_gallery_e", 3.6, -6.1, 2.4, .8, 5.5))
    return {"props": on(WHARF, *nave) + on(ALOFT, *up), "lights": lights}


def V(name, x, y, z, yaw, pitch=0, level=55, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("prints", 6.6, 1.67, -9.0, 120, -42), V("letters", 2.0, 3.0, -11.5, 180, 24), V("beak", -3.6, 2.4, -11.8, 75, 12),
    V("enter", 7.1, 1.67, -9.3, 72, 6), V("aisle", 5.2, 1.67, -11.0, 90, 8), V("high", 6.8, 6.2, -7.0, 62, -14), V("pulpit", -3.9, 1.67, -9.0, 118, 14),
    V("pulpit_side", -6.3, 1.67, -8.0, 160 - 180 + 40, 12), V("preacher", -6.9, 3.97, -11.0, 270, -12), V("bible", 0, 0, 0, 0, 0, station="Generated/Props/ChapelBible/Station", use=True),
    V("pew", 1.0, 1.2, -9.3, 80, 8), V("pew_row", -.4, 1.67, -11.0, 20, -28), V("pew_south", 2.2, 1.67, -6.6, 40, -14), V("tablets_n", -5.6, 1.67, -13.3, 80, 4), V("tablets_s", -5.4, 1.67, -7.2, 100, 2),
    V("coat", -5.6, 1.67, -7.0, 205 - 60, -6), V("stove", 1.6, 1.67, -7.4, 190, -14), V("under", 6.8, 1.67, -6.6, 88, 0), V("blank", 6.0, 1.67, -7.2, 200, -2), V("door", 4.9, 1.67, -11.6, 262, -8), V("box", 6.4, 1.67, -11.0, 270, -14),
    V("window", -1.0, 1.67, -11.0, 20, 14), V("window_high", 1.0, 5.87, -7.2 + .6, 10, -4), V("back", -6.0, 1.67, -9.8, 250, 12), V("painting", -2.5, 3.0, -11.0, 90, 14), V("ship", -2.0, 5.9, -7.2 + .4, 330, 0), V("ceiling", 3.0, 1.67, -9.6, 60, 48),
    V("organ", 1.5, 1.67, -5.6, 40, -14, 56), V("organ_play", 0, 0, 0, 0, 0, 56, station="Generated/Props/ChapelOrgan/Station", use=True), V("gallery_w", 2.6, 1.67, -6.4, 90, -6, 56), V("gallery_e", -5.0, 1.67, -6.8, 262, -4, 56), V("cupboard", -6.6, 1.5, -6.6, 90, -6, 56), V("look_down", 5.4, 1.67, -7.3, 62, -18, 56),
]
