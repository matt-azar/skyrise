"""Tobias Wren's bindery and printing shop. Scripts are in game/props/lib/bindery_*.gd.

A book goes round the room: desk, type frame and iron press on the west and in the middle, then
folding, sewing, glue, shears and the island bench on the east. The walk along z -8 stays clear.
"""
from lib_kit import *

PROPS = {}
WORN, INK, CAST = "#7a5630 r0.75", "#16161a r0.45", "#1f2226 r0.42 m0.35" # Rubbed oak, printer's ink, painted cast iron
STEEL, MARBLE, FELT = "#8f9498 r0.32 m0.85", "#cfcabd r0.25", "#5d5a4a r1"
TOP = 0.9 # Every bench


def add(name, boxes=None, script=None, **k): PROPS["lib_bindery_" + name] = prop(boxes, script=script and "lib/bindery_" + script, **k)
def leg(x, z, h, w=.07, m=OAK): return lathe([[0, 0], [w * .5, 0], [w * .55, .03], [w * .32, .06], [w * .5, h * .22], [w * .6, h * .5], [w * .36, h * .74], [w * .6, h * .8], [w * .6, h], [0, h]], x, 0, z, m, sides=12)
def knob(x, y, z, m=BRASS, w=.028): return lathe([[0, 0], [w * .3, 0], [w * .25, w * .4], [w * .5, w * .7], [w * .4, w * 1.05], [0, w * 1.1]], x, y - w * .55, z, m, sides=12, turn=[90, 0, 0])
def table(w, d, h=TOP, wood=OAK, shelf=True):
    """A bench with square legs, an apron, a shelf below and a top worn at the front edge."""
    q = [hit(w, h, d, 0, 0, 0), b(w, .05, d, 0, h - .05, 0, wood, r=.01), b(w - .16, .012, .06, 0, h - .008, d / 2 - .025, WORN, r=.005), b(w - .1, .12, d - .1, 0, h - .17, 0, OAK_DARK)]
    q += [b(.09, h - .05, .09, sx * (w / 2 - .07), 0, sz * (d / 2 - .07), wood, r=.008) for sx in (-1, 1) for sz in (-1, 1)]
    if shelf: q += [b(w - .12, .03, d - .12, 0, .16, 0, wood)]
    return q
def leaf(w, d, x, y, z, turn=0, m=PAPER): return b(w, .0012, d, x, y, z, m, turn=[0, turn, 0])
def heap(w, d, h, x, y, z, n=6, m=PAPER): return [b(w, h / n - .0006, d, x + ((i * 7) % 5 - 2) * .0015, y + i * h / n, z + ((i * 3) % 5 - 2) * .0015, m, turn=[0, ((i * 5) % 7 - 3) * .5, 0]) for i in range(n)]
def bottle(x, y, z, c, h=.11): return [lathe([[0, 0], [.024, 0], [.026, .006], [.026, h * .62], [.01, h * .78], [.01, h * .95], [.013, h], [0, h]], x, y, z, c, sides=14), cyl(.018, .014, x, y + h - .002, z, "#6b4a2c r0.9")]


# --- 1. The writing desk. The typewriter's moving parts are in bindery_desk.gd
desk = table(1.5, .72, .76, shelf=False) + [b(.42, .56, .6, .5, .06, 0, OAK, r=.006), *[b(.36, .16, .012, .5, .1 + i * .18, .302, OAK_DARK, r=.004) for i in range(3)], *[knob(.5, .18 + i * .18, .314) for i in range(3)],
    b(1.5, .18, .02, 0, .76, -.34, OAK), b(1.5, .02, .18, 0, .94, -.27, OAK), *[b(.02, .18, .16, x, .76, -.26, OAK) for x in (-.74, -.3, .3, .74)]]
desk += [b(.62, .006, .46, -.12, .76, .06, "lib_leather_loose", r=.002)] # A lapis leather mat under the typewriter
desk += [*heap(.2, .14, .06, -.52, .76, -.25, 5), *heap(.2, .14, .035, .52, .76, -.25, 4, CARD), *heap(.21, .28, .03, .46, .76, .1, 5), b(.05, .03, .09, .46, .79, .1, "#4c5f8a r0.3", r=.012)]
desk += [lathe([[0, 0], [.035, 0], [.036, .02], [.03, .08], [.034, .1], [.032, .1], [.028, .08], [.03, .02], [0, .012]], -.6, .76, .1, "#7e8c74 r0.35", sides=16), *[tube([[-.6 + a * .01, .77, .1], [-.6 + a * .03, .93 + a * a * .004, .1 + c * .02]], .0035, m, sides=6) for a, c, m in ((-1, 1, "#22355c r0.4"), (0, -1, "#7a2a22 r0.4"), (1, .5, "#b08a35 r0.4"))]]
add("desk", desk, "desk")
add("chair", [hit(.44, .46, .44, 0, 0, 0), hit(.44, .98, .08, 0, 0, -.2), b(.44, .035, .43, 0, .43, 0, OAK, r=.012), b(.38, .03, .36, 0, .463, .01, LEATHER, r=.012), *[tube([[sx * .16, .43, sz * .16], [sx * .2, 0, sz * .2]], .018, OAK) for sx in (-1, 1) for sz in (-1, 1)],
    *[tube([[x, .46, -.18], [x * 1.1, .94, -.24]], .009, OAK, sides=6) for x in (-.17, -.1, -.03, .03, .1, .17)], b(.46, .07, .024, 0, .92, -.243, OAK, r=.01), *[tube([[sx * .19, .16, -.17], [sx * .19, .16, .17]], .01, OAK, sides=6) for sx in (-1, 1)]], seats=[{"at": [0, .493, .02], "size": [.46, 1.0, .46]}])
add("stool", [hit(.36, .6, .36, 0, 0, 0), cyl(.34, .04, 0, .56, 0, OAK), cyl(.3, .014, 0, .598, 0, WORN), *[tube([[.09 * math.cos(a), .57, .09 * math.sin(a)], [.17 * math.cos(a), 0, .17 * math.sin(a)]], .017, OAK) for a in (math.radians(d) for d in (45, 135, 225, 315))],
    tube([[.145 * math.cos(math.radians(d)), .2, .145 * math.sin(math.radians(d))] for d in range(45, 406, 30)], .009, BRASS, sides=6)], seats=[{"at": [0, .612, 0], "size": [.42, .9, .42]}])

# --- 2. The type frame: a pair of cases on a slope, drawers of type below
CELLS = [(-.42, .28), (-.14, .28), (.14, .28), (.42, .28)]
def type_case(y, z, lean, cols, rows, wide=.84, deep=.38, x=0):
    """A shallow tray in compartments, leaning toward the compositor."""
    c, s_ = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    def at(u, up, v): return x + u, y + up * c - v * s_, z + v * c + up * s_
    q = []
    def bar(w, h, d, u, up, v, m):
        px, py, pz = at(u, up + h / 2, v); q.append(b(w, h, d, px, py - h / 2, pz, m, turn=[lean, 0, 0]))
    bar(wide, .012, deep, 0, 0, 0, OAK_DARK); bar(wide + .02, .045, .016, 0, 0, deep / 2, OAK); bar(wide + .02, .045, .016, 0, 0, -deep / 2, OAK)
    for i in range(cols + 1): bar(.016 if i in (0, cols) else (.012 if i * 2 == cols else .005), .04, deep, (i / cols - .5) * wide, 0, 0, OAK)
    for i in range(1, rows): bar(wide, .036, .005, 0, 0, (i / rows - .5) * deep, OAK)
    return q
frame = [hit(1.7, 1.0, .6, 0, 0, -.02), hit(1.7, 1.35, .2, 0, 0, -.25), b(1.7, .07, .62, 0, 0, 0, OAK_DARK), b(1.7, .86, .56, 0, .07, -.01, OAK, r=.006), *[b(.74, .078, .014, sx * .41, .12 + i * .092, .276, OAK_DARK, r=.004) for sx in (-1, 1) for i in range(8)],
    *[b(.1, .022, .012, sx * .41, .15 + i * .092, .288, BRASS, r=.003) for sx in (-1, 1) for i in range(8)], b(.03, .98, .62, -.86, 0, 0, OAK, r=.005), b(.03, .98, .62, .86, 0, 0, OAK, r=.005),
    b(1.7, .02, .5, 0, .985, .02, OAK, turn=[16, 0, 0]), b(1.72, .035, .03, 0, .94, .3, OAK, r=.006), b(1.7, .02, .32, 0, 1.24, -.22, OAK, turn=[42, 0, 0]), b(.05, .42, .1, -.8, .95, -.3, OAK), b(.05, .42, .1, .8, .95, -.3, OAK)]
frame += type_case(1.01, .04, 16, 13, 5, 1.0, .42, -.3) + type_case(1.275, -.215, 42, 14, 7, 1.0, .33, -.3)
frame += [b(.5, .018, .36, .54, 1.03, .04, STEEL, r=.003, turn=[16, 0, 0])] # The galley
add("frame", frame, "frame")
drawers = [hit(1.24, 1.12, .62, 0, 0, 0), b(1.24, .08, .62, 0, 0, 0, OAK_DARK), b(1.2, .02, .56, 0, 1.04, 0, OAK), b(.03, 1.0, .6, -.605, .08, 0, OAK), b(.03, 1.0, .6, .605, .08, 0, OAK), b(1.2, 1.0, .02, 0, .08, -.29, OAK), b(1.3, .045, .68, 0, 1.075, 0, OAK, r=.012), *[b(1.18, .008, .56, 0, .08 + i * .096, 0, OAK_DARK) for i in range(1, 10)]]
add("drawers", drawers, "drawers")
add("tray", [b(1.16, .01, .52, 0, .006, 0, OAK_DARK), b(1.17, .08, .02, 0, .004, .29, OAK, r=.004), *[b(1.16, .045, .008, 0, .01, z, OAK) for z in (-.255, -.15, -.045, .06, .165, .262)], *[b(.006, .042, .52, (i / 14 - .5) * 1.15, .01, 0, OAK) for i in range(15)], b(.13, .03, .006, 0, .036, .302, BRASS, r=.002), b(.18, .034, .004, -.36, .032, .301, CARD),
    tube([[-.05, .03, .3], [-.045, .018, .322], [.045, .018, .322], [.05, .03, .3]], .004, BRASS, sides=6)])
stone = table(1.0, .66, .86) + [b(1.06, .05, .7, 0, .86, 0, MARBLE, r=.006)]
stone += [q for x, z, w, d in ((-.2, .02, .34, .44),) for q in (b(w, .02, .018, x, .911, z - d / 2, CAST), b(w, .02, .018, x, .911, z + d / 2, CAST), b(.018, .02, d, x - w / 2, .911, z, CAST), b(.018, .02, d, x + w / 2, .911, z, CAST), b(w - .04, .012, d - .04, x, .911, z, OAK_DARK), b(w - .12, .019, .1, x, .911, z - .1, STEEL), b(w - .16, .019, .05, x, .911, z + .04, STEEL))]
stone += [b(.09, .06, .06, .28, .911, -.2, WORN, r=.01), cyl(.022, .2, .28, .93, -.06, OAK, turn=[90, 0, 0]), *[b(.03, .02, .045, .18 + i * .05, .911, .12 + (i % 2) * .05, WORN, turn=[0, i * 33, 0]) for i in range(4)], *[b(.02 + .004 * i, .018, .3 - i * .03, .36 + i * .03, .911, .14, OAK_DARK) for i in range(4)]]
add("stone", stone)

# --- 3. The Albion. Its bed, tympan, bar and platen are in bindery_press.gd
def foot(x, z, yaw): return prism([[-.02, 0], [.3, 0], [.33, .03], [.31, .07], [.25, .08], [.16, .1], [.09, .2], [.05, .42], [-.02, .42]], .085, x, 0, z, CAST, turn=[0, yaw, 0])
def paw(x, z): return [sph(.13, .09, .12, x, 0, z, CAST, 14), *[sph(.05, .055, .05, x + (.05 if x > 0 else -.05), 0, z + d, CAST, 10) for d in (-.038, 0, .038)]]
CHEEK = .39
press = [hit(.34, 1.7, .2, 0, 0, sz * CHEEK) for sz in (-1, 1)] + [hit(1.9, .82, .5, -.72, 0, 0)]
for sz in (-1, 1):
    press += [foot(.06, sz * CHEEK, 0), foot(-.06, sz * CHEEK, 180), *paw(.36, sz * CHEEK), *paw(-.36, sz * CHEEK)]
    press += [b(.16, 1.2, .1, 0, .36, sz * CHEEK, CAST, r=.02), b(.2, .05, .14, 0, .62, sz * CHEEK, CAST, r=.015), b(.2, .05, .14, 0, 1.2, sz * CHEEK, CAST, r=.015), b(.05, .5, .02, 0, .68, sz * (CHEEK + .055), GILT, r=.006), lathe([[0, 0], [.03, .004], [.038, .012], [.02, .02], [0, .024]], 0, 1.33, sz * (CHEEK + .05), GILT, sides=16, turn=[sz * 90, 0, 0])]
press += [prism([[-.5, 0], [-.46, .1], [-.36, .22], [-.2, .3], [-.08, .33], [.08, .33], [.2, .3], [.36, .22], [.46, .1], [.5, 0], [.34, 0], [.27, .08], [.14, .13], [0, .15], [-.14, .13], [-.27, .08], [-.34, 0]], .17, 0, 1.5, 0, CAST, turn=[0, 90, 0]),
    b(.2, .04, .3, 0, 1.8, 0, CAST, r=.012), *[tube([[.09 * f, 1.62 + .02 * math.sin(k), .3 - k * .1] for k in range(7)], .008, GILT, sides=6) for f in (-1, 1)],
    lathe([[0, 0], [.075, 0], [.085, .015], [.07, .04], [.05, .06], [.052, .2], [.07, .22], [.075, .245], [.05, .26], [.035, .29], [.05, .33], [.03, .38], [.012, .4], [0, .42]], 0, 1.83, 0, BRASS, sides=24), # The spring box
    b(.24, .22, .14, 0, 1.38, 0, CAST, r=.03), lathe([[0, 0], [.06, 0], [.066, .02], [.05, .05], [.05, .12], [0, .12]], 0, 1.28, 0, CAST, sides=20)]
press += [b(2.0, .05, .045, -.62, .745, sz * .19, CAST, r=.008) for sz in (-1, 1)] + [b(1.98, .008, .02, -.62, .795, sz * .19, STEEL) for sz in (-1, 1)]
press += [b(.06, .04, .5, -1.58, .75, 0, CAST, r=.008), lathe([[0, 0], [.09, 0], [.1, .02], [.05, .05], [.03, .1], [.026, .4], [.04, .44], [.028, .48], [.03, .68], [.045, .75], [0, .75]], -1.5, 0, 0, CAST, sides=18), b(.05, .05, .8, 0, .69, 0, CAST), b(.05, .05, .8, .3, .69, 0, CAST),
    cyl(.14, .3, -.62, .52, 0, CAST, turn=[90, 0, 0]), *[tube([[-.6, .66, z], [-1.5, .72, z]], .006, "#5b4630 r0.9", sides=5) for z in (-.06, .06)], tube([[-.62, .67, -.24], [-.62, .67, .4]], .016, STEEL)]
# The ink table behind the bed's outer end
press += [hit(.62, .86, .42, -1.0, 0, -.66), b(.62, .04, .42, -1.0, .82, -.66, OAK, r=.008), *[b(.05, .82, .05, -1.0 + sx * .27, 0, -.66 + sz * .17, OAK) for sx in (-1, 1) for sz in (-1, 1)], b(.4, .02, .32, -1.06, .86, -.66, MARBLE, r=.004), b(.24, .002, .26, -1.08, .88, -.66, INK, r=.001),
    lathe([[0, 0], [.04, 0], [.042, .05], [.044, .052], [.044, .06], [0, .06]], -.76, .86, -.56, CAST, sides=18), cyl(.074, .004, -.76, .918, -.56, INK), b(.02, .004, .16, -.78, .925, -.6, STEEL, turn=[8, 24, 0]), b(.56, .02, .36, -1.0, .2, -.66, OAK), *heap(.2, .2, .08, -1.1, .22, -.66, 4, "#8a8068 r1")]
add("press", press, "press")
add("heap", table(.86, .64, .72) + [*heap(.46, .34, .2, -.14, .72, 0, 12), b(.1, .05, .06, .3, .72, .1, "#4a4c4e r0.4 m0.6", r=.012), b(.86, .06, .02, 0, .72, -.31, OAK, r=.004)], "heap")

# --- 4 and 5. The long bench: folding at the left, the sewing frame at the right
bench = table(2.7, .74) + [b(.8, .012, .54, -.72, TOP, .02, "#3c4a3f r0.8", r=.004), *heap(.42, .3, .05, -1.13, TOP + .012, -.06, 5)]
bench += [b(.62, .035, .34, .66, TOP, .0, OAK, r=.006), *[lathe([[0, 0], [.022, 0], [.024, .02], [.013, .035], [.013, .4], [.02, .42], [0, .44]], .66 + sx * .28, TOP + .03, .12, WORN, sides=14) for sx in (-1, 1)], cyl(.026, .56, .66, TOP + .4 - .28 + .013, .12, OAK, turn=[0, 0, 90]),
    *[lathe([[0, 0], [.026, 0], [.03, .015], [.026, .03], [0, .03]], .66 + sx * .28, TOP + .37, .12, WORN, sides=14) for sx in (-1, 1)], *[b(.016, .37, .0012, .66 + x, TOP + .035, .13, "#e8dfc8 r1") for x in (-.07, 0, .07)]]
for i, c in enumerate(("#e4d9bd", "#22355c", "#7a2a22", "#b08a35", "#3f6257")): bench += [lathe([[0, 0], [.022, 0], [.022, .006], [.008, .01], [.008, .05], [.022, .054], [.022, .06], [0, .06]], 1.08 + (i % 3) * .065, TOP, -.22 + (i // 3) * .07, WORN, sides=12), lathe([[0, 0], [.018, 0], [.0195, .02], [.018, .04], [0, .04]], 1.08 + (i % 3) * .065, TOP + .01, -.22 + (i // 3) * .07, c + " r0.7", sides=12)]
bench += [sph(.05, .04, .05, 1.22, TOP, .06, "#c9a24e r0.4", 12), b(.09, .02, .05, 1.15, TOP, .2, "#7a2a22 r0.9", r=.008), *[tube([[1.13 + i * .012, TOP + .02, .2], [1.128 + i * .013, TOP + .05, .196 + (i % 2) * .01]], .001, STEEL, sides=4) for i in range(4)], *heap(1.0, .5, .1, -.6, .19, 0, 5, "#d8cba8 r1"), *heap(.5, .4, .16, .7, .19, 0, 5, CARD)]
add("bench", bench, "sewing")
add("folding", script="folding")

# --- 6. Glue and the nipping press
nip = table(1.3, .7) + [b(.5, .05, .4, -.32, TOP, 0, CAST, r=.012), b(.46, .012, .36, -.32, TOP + .05, 0, STEEL, r=.004), *[b(.055, .44, .07, -.32 + sx * .215, TOP + .04, 0, CAST, r=.018) for sx in (-1, 1)],
    prism([[-.25, 0], [-.25, .05], [-.12, .1], [0, .13], [.12, .1], [.25, .05], [.25, 0], [.18, 0], [.06, .03], [-.06, .03], [-.18, 0]], .09, -.32, TOP + .46, 0, CAST), lathe([[0, 0], [.04, 0], [.045, .02], [.036, .04], [.036, .1], [.044, .12], [0, .12]], -.32, TOP + .5, 0, BRASS, sides=18),
    *[lathe([[0, 0], [.012, .002], [.018, .008], [0, .012]], -.32 + sx * .215, TOP + .3, .036, GILT, sides=12, turn=[90, 0, 0]) for sx in (-1, 1)]]
nip += [lathe([[0, 0], [.07, 0], [.075, .01], [.07, .09], [.074, .1], [.068, .1], [.064, .09], [.066, .015], [0, .015]], .12, TOP, -.14, "#6d6f70 r0.4 m0.6", sides=20), cyl(.128, .004, .12, TOP + .075, -.14, "#a8742c r0.15"), b(.3, .012, .22, .28, TOP, .16, "#2c3a34 r0.9", r=.004), *heap(.16, .22, .1, .5, TOP, -.18, 4, WORN), *heap(.5, .4, .2, .2, .19, 0, 6, "#b59e78 r1")]
add("nip", nip, "nipping")
add("mugs", script="mugs")

# --- 7. The board shears
shears = [hit(1.3, .86, .72, 0, 0, 0), b(1.3, .045, .7, 0, .82, 0, OAK, r=.006), b(1.2, .012, .02, 0, .866, -.3, BRASS), *[q for sx in (-1, 1) for q in (prism([[-.33, 0], [-.22, 0], [-.1, .3], [.1, .3], [.22, 0], [.33, 0], [.2, .5], [.24, .82], [-.24, .82], [-.2, .5]], .05, sx * .56, 0, 0, CAST, turn=[0, 90, 0]),)], tube([[-.56, .28, 0], [.56, .28, 0]], .018, CAST),
    b(1.3, .05, .025, 0, .835, .355, STEEL, r=.003), *[b(.003, .001, .55, -.5 + i * .1, .866, .0, INK) for i in range(11)], *heap(.5, .36, .14, .1, .3, 0, 5, "#a8916a r1"), b(.9, .02, .5, 0, .28, 0, OAK)]
add("shears", shears, "shears")

# --- 8 and 9. The island: cover the book at the left, gild it at the right
isle = table(2.4, 1.0) + [b(.86, .01, .62, -.62, TOP, .1, "#c9b98f r0.9", r=.003), b(2.3, .03, .9, 0, .45, 0, OAK)]
rolls = ("#22355c", "#5e211c", "#3f6257", "#9a6a3c", "#26241f", "#4a2a42", "#b08a35", "#d9ccaa")
isle += [q for i, c in enumerate(rolls) for q in (cyl(.085, .8, -.85 + (i % 4) * .13, .54 + (i // 4) * .1 - .4 + .04, -.05, c + " r0.75", turn=[90, 0, 0]),)]
isle += [b(.36, .02, .3, .62, TOP, .1, OAK_DARK, r=.004), b(.2, .08, .25, .62, TOP + .02, .1, FELT, r=.012), b(.07, .1, .3, .47, TOP + .02, .1, OAK, r=.008), b(.07, .1, .3, .77, TOP + .02, .1, OAK, r=.008), *[tube([[.42, TOP + .07, .1 + sz * .1], [.82, TOP + .07, .1 + sz * .1]], .012, WORN) for sz in (-1, 1)]] # The finishing press
isle += [lathe([[0, 0], [.09, 0], [.095, .02], [.07, .04], [.07, .1], [.1, .12], [.1, .13], [0, .13]], 1.0, TOP, -.22, CAST, sides=20), tube([[1.1 * 1.0 - .02, TOP + .02, -.22], [1.16, TOP + .02, -.3], [1.17, .5, -.42]], .006, BRASS, sides=6), *[sph(.012, .03, .012, 1.0 + .05 * math.cos(a), TOP + .13, -.22 + .05 * math.sin(a), "#4f7fe0 g3", 6) for a in (0, 1.05, 2.1, 3.14, 4.19, 5.24)],
    b(.22, .02, .16, .3, TOP, -.3, "#7a2a22 r0.8", r=.006), *[b(.075, .001, .075, .26 + i * .02, TOP + .021 + i * .001, -.3 + i * .008, "#e6b84c r0.25 m0.9", turn=[0, i * 14, 0]) for i in range(3)], b(.5, .05, .1, .55, TOP, -.4, OAK, r=.008), *[lathe([[0, 0], [.006, 0], [.005, .06], [.014, .075], [.015, .14], [.009, .165], [0, .17]], .36 + i * .055, TOP + .03, -.4, WORN if i % 2 else OAK_DARK, sides=10) for i in range(8)]]
add("island", isle, "cover")
add("finish", script="finishing")

# --- The marbling tray
tray = table(1.4, .92, .84) + [b(.86, .05, .66, 0, .84, 0, "#3a3f42 r0.4 m0.5", r=.01), b(.8, .012, .6, 0, .882, 0, "#d8d2c0 r0.3"), *heap(.34, .26, .03, -.55, .84, .2, 4)]
for i, c in enumerate(("#1b1a1c", "#22355c", "#8d2f24", "#c08a2c", "#4a7a6a", "#e8e0cc")): tray += [lathe([[0, 0], [.028, 0], [.032, .004], [.036, .05], [.034, .05], [.03, .008], [0, .008]], .58, .84, -.34 + i * .12, "#d6cfbd r0.3", sides=14), cyl(.064, .003, .58, .877, -.34 + i * .12, c + " r0.2"), tube([[.58, .88, -.34 + i * .12], [.63, .98, -.32 + i * .12]], .004, WORN, sides=5)]
tray += [b(.6, .03, .02, -.0, .5, -.3, OAK, r=.004), b(.02, .03, .5, -.35, .5, 0, OAK), *[b(.003, .05, .003, -.28 + i * .04, .45, -.3, STEEL) for i in range(15)]]
add("marbling", tray, "marbling")
add("rail", [b(1.5, .03, .03, 0, 0, 0, OAK, r=.006), *[b(.02, .02, .16, sx * .7, .0, -.08, OAK) for sx in (-1, 1)]], "rail")

# --- The small press for cards, and the line they dry on
small = table(1.3, .62) + [b(.42, .03, .3, 0, TOP, 0, OAK, r=.006), b(.3, .05, .24, 0, TOP + .03, -.01, CAST, r=.015), *[prism([[-.12, 0], [.1, 0], [.12, .06], [.06, .2], [.05, .36], [-.03, .4], [-.08, .34], [-.06, .18]], .03, sx * .15, TOP + .06, 0, CAST, turn=[0, sx * 90 if sx < 0 else -90, 0]) for sx in (-1, 1)],
    tube([[-.15, TOP + .12, .02], [.15, TOP + .12, .02]], .012, STEEL), tube([[-.15, TOP + .39, -.03], [.15, TOP + .39, -.03]], .012, STEEL), *heap(.12, .09, .05, -.42, TOP, .1, 6, "#efe6cf r0.9"), b(.24, .004, .2, .42, TOP, .06, MARBLE), b(.12, .002, .12, .42, TOP + .004, .06, INK), *bottle(.56, TOP, -.18, "#1d1c20 r0.2"), *bottle(.48, TOP, -.2, "#2b3f70 r0.2", .09), *heap(.9, .4, .14, 0, .19, 0, 5, CARD)]
add("card_press", small, "card_press")
add("line", [b(.03, .1, .04, -1.0, -.05, .02, OAK, r=.006), b(.03, .1, .04, 1.0, -.05, .02, OAK, r=.006), tube([[x / 5 - 1, -.03 * (1 - (x / 5 - 1) ** 2), .045] for x in range(11)], .0025, "#c9b98f r1", sides=5)], "line")

# --- Around the room
rack = [hit(1.3, 1.1, .4, 0, 0, 0), *[b(.05, 1.5, .36, sx * .62, 0, 0, OAK, r=.006) for sx in (-1, 1)], b(1.3, .05, .38, 0, .06, 0, OAK), b(1.24, 1.4, .02, 0, .06, -.17, OAK_DARK), b(1.32, .05, .4, 0, 1.48, 0, OAK, r=.01)]
for i, (c, w) in enumerate(zip(("#26241f", "#22355c", "#5e211c", "#9a6a3c", "#3f6257", "#b08a35", "#8d9396", "#4a2a42", "#d9ccaa", "#4d5530"), (.13, .12, .14, .15, .12, .11, .12, .11, .1, .1))): # Rolls lying on pegs, with a loose end hanging
    y, z = .16 + (i % 5) * .255, .06 if i < 5 else -.08
    x = -.3 if i < 5 else .3
    rack += [cyl(w, .56, x, y - .28 + w / 2, .0, c + " r0.72", turn=[0, 0, 90]), cyl(.03, .6, x, y - .3 + w / 2, .0, WORN, turn=[0, 0, 90]), b(.5, .07 + (i % 3) * .02, .003, x, y - .03 - (i % 3) * .02, w / 2 - .001, c + " r0.72")]
add("rack", rack)
guil = [hit(1.05, 1.5, .85, 0, 0, 0), b(1.0, .05, .8, 0, .82, 0, STEEL, r=.006), *[q for sx in (-1, 1) for q in (b(.09, 1.5, .16, sx * .46, 0, -.06, CAST, r=.02), prism([[-.36, 0], [.36, 0], [.3, .06], [.1, .3], [.1, .8], [-.1, .8], [-.1, .3], [-.3, .06]], .06, sx * .46, 0, 0, CAST, turn=[0, 90, 0]))], b(1.0, .14, .12, 0, 1.38, -.06, CAST, r=.02), b(.84, .1, .03, 0, 1.12, .02, CAST, r=.006), b(.84, .06, .008, 0, 1.06, .03, STEEL),
    lathe([[0, 0], [.03, 0], [.03, .26], [.05, .28], [0, .3]], 0, 1.14, -.06, STEEL, sides=16), b(.84, .02, .4, 0, .87, -.2, OAK), tube([[-.42, .99, .1], [-.2, .94, .12], [0, .96, .13], [.2, .94, .12], [.42, .99, .1]], .011, CAST, sides=6), b(.07, .09, .03, 0, .88, .13, BRASS, r=.01), tube([[-.02, .97, .13], [-.02, 1.0, .13], [.02, 1.0, .13], [.02, .97, .13]], .006, STEEL, sides=6)]
add("guillotine", guil, "guillotine")
stove = [hit(.6, .95, .6, 0, 0, 0), b(.86, .03, .86, 0, 0, 0, "#6b5a50 r0.9", r=.004), *[tube([[.15 * sx, .22, .15 * sz], [.23 * sx, .1, .23 * sz], [.24 * sx, .03, .24 * sz]], .022, CAST) for sx in (-1, 1) for sz in (-1, 1)],
    lathe([[0, 0], [.2, 0], [.23, .04], [.22, .1], [.27, .22], [.285, .34], [.25, .48], [.21, .54], [.24, .57], [.27, .58], [.27, .61], [0, .62]], 0, .18, 0, CAST, sides=28), lathe([[0, 0], [.11, 0], [.1, .025], [0, .03]], .06, .8, .04, CAST, sides=20), tube([[0, .78, -.14], [0, 2.8, -.14], [0, 3.1, -.2], [0, 3.3, -.42]], .06, CAST, sides=14), *[lathe([[.062, 0], [.07, .01], [.062, .02]], 0, y, -.14, BRASS, sides=16) for y in (1.3, 2.1)],
    b(.24, .26, .24, .55, .03, .1, "#5a4a3a r0.9", r=.01), *[cyl(.07, .34, .55 + dx, .12 + dy, .1 + dz, "#7a5b3c r1", turn=[90, 0, 0]) for dx, dy, dz in ((-.05, 0, 0), (.05, 0, .01), (0, .07, -.01))], lathe([[0, 0], [.1, 0], [.12, .02], [.13, .12], [.12, .15], [.04, .17], [0, .175]], .2, .81, -.0, "#3f6257 r0.3", sides=20), tube([[.3, .9, .04], [.36, .95, .08], [.38, .97, .1]], .012, "#3f6257 r0.3", sides=8)]
add("stove", stove, "stove")
add("cushion", [lathe([[0, 0], [.2, 0], [.25, .03], [.25, .07], [.2, .1], [.12, .07], [0, .055]], 0, 0, 0, "#3b4f86 r1", sides=24), b(.42, .03, .42, 0, 0, 0, "#6b4a34 r1", r=.012)], "cushion")
add("apron", [b(.14, .05, .02, 0, 1.68, .0, OAK_DARK, r=.006), tube([[0, 1.7, .02], [0, 1.69, .07], [0, 1.72, .08]], .007, BRASS, sides=6)], "apron")
add("slate", [b(.92, 1.0, .03, 0, 0, .0, OAK, r=.008), b(.84, .92, .01, 0, .04, .012, "#262b2c r0.9"), b(.86, .02, .05, 0, -.0, .03, OAK, r=.005), b(.05, .012, .012, .2, .02, .04, "#e8e4d8 r1"), b(.09, .03, .035, -.2, .02, .035, "#5d5a4a r1", r=.006)], "slate")
add("proof", script="proof")
add("print", script="print")
add("paws", script="paws")
add("pendant", [tube([[0, 0, 0], [0, -.95, 0]], .006, IRON, sides=6), lathe([[0, 0], [.05, 0], [.03, -.03], [0, -.03]][::-1], 0, 0, 0, IRON, sides=16), lathe([[.19, -1.18], [.195, -1.17], [.1, -1.05], [.03, -1.0], [.025, -.94], [0, -.94]], 0, 0, 0, "#3a5a50 r0.4 m0.4", sides=24), lathe([[0, -1.0], [.028, -1.0], [.095, -1.06], [.183, -1.178]][::-1], 0, 0, 0, "#efe0c0 r0.6 g0.7", sides=24), sph(.07, .09, .07, 0, -1.16, 0, GLOW, 12)])
add("rug", [b(3.0, .008, 1.5, 0, 0, 0, "lib_carpet", r=.003), *[b(3.0, .009, .04, 0, 0, sz * .7, "#b08c46 r0.95") for sz in (-1, 1)], *[b(.04, .009, 1.44, sx * 1.46, 0, 0, "#b08c46 r0.95") for sx in (-1, 1)]])
add("rag_bin", [lathe([[0, 0], [.15, 0], [.18, .42], [.19, .43], [.18, .44], [.17, .42], [.14, .02], [0, .02]], 0, 0, 0, "#5a5f63 r0.5 m0.5", sides=22, solid=True), sph(.28, .14, .26, 0, .33, 0, "#c9bfa6 r1", 12), sph(.16, .1, .18, .04, .4, .03, "#3a3b45 r1", 10)])
add("panels", [q for x0, x1 in ((-7.84, 7.84),) for q in [b(x1 - x0, .14, .03, 0, 0, .015, OAK_DARK, r=.006), b(x1 - x0, .06, .05, 0, 2.62, .025, OAK, r=.012), b(x1 - x0, .1, .035, 0, 3.9, .02, OAK, r=.015)] + [b(.09, 2.5, .025, x0 + (x1 - x0) * i / 12, .13, .012, OAK, r=.005) for i in range(13)]]) # On the core's wall
CASE = dict(bays=2, shelves=6, depth=.3)
PROPS["lib_bindery_case"] = case(**CASE)

PICTURES = [ # name, x, z, yaw, middle height, longer side
    ("plain", -7.84, -11.05, 90, 2.1, .62), ("caslon", -7.84, -11.72, 90, 2.1, .62), ("title", -7.84, -12.4, 90, 2.1, .62), ("alphabet", -7.84, -13.1, 90, 2.1, .62), ("printers", -7.84, -13.85, 90, 1.7, .5), ("troy", -7.84, -13.85, 90, 2.4, .62), ("thumb", -7.84, -10.4, 90, 1.95, .34),
    ("exhibition", 7.84, -10.1, -90, 1.95, 1.0), ("binder", 7.84, -11.0, -90, 1.9, .62), ("press", 7.84, -13.3, -90, 1.9, .62), ("foundry", 7.84, -14.15, -90, 1.9, .62),
    ("upper", -3.9, -14.84, 0, 2.28, .74), ("lower", -3.9, -14.84, 0, 1.83, .74),
]


def place():
    p = lambda name, kind, x, z, yaw=0, y=None, **k: P("bindery_" + name, "lib_bindery_" + kind, x, z, yaw, y, **k)
    d = lambda name, x, z, yaw=0, y=None, **k: P("bindery_note_" + name, "document", x, z, yaw, y, text="lib_bindery/" + name, **k)
    props = [
        p("panels", "panels", 0, -5.15, 180), p("rug", "rug", -.8, -10.6),
        p("desk", "desk", -5.9, -14.42), p("chair", "chair", -5.0, -13.72, 200), p("frame", "frame", -3.55, -14.42), p("stone", "stone", -1.75, -14.42), p("paws", "paws", -1.75, -14.42),
        p("press", "press", -.1, -12.0), p("heap", "heap", -2.75, -12.0), p("drawers", "drawers", -7.52, -11.75, 90),
        p("bench", "bench", 2.35, -14.42), p("folding", "folding", 2.35, -14.42), p("bench_stool", "stool", 3.05, -13.6), p("nip", "nip", 4.65, -14.42), p("mugs", "mugs", 5.0, -14.2, 0, TOP),
        p("shears", "shears", 2.35, -11.9), p("island", "island", 4.9, -11.6), p("finish", "finish", 4.9, -11.6), p("island_stool", "stool", 5.5, -10.6),
        p("marbling", "marbling", -5.2, -11.35), p("rail", "rail", -7.84, -9.7, 90, 1.75),
        p("card_press", "card_press", -5.0, -5.6, 180), p("line", "line", -2.9, -5.16, 180, 1.95), p("case_1", "case", .2, -5.33, 180, case_id="bindery_case_1", number=61, full=.8, **CASE),
        p("slate", "slate", 2.15, -5.17, 180, 1.15), p("rack", "rack", 3.65, -5.42, 180), p("proof", "proof", 5.1, -5.16, 180, 1.65), p("guillotine", "guillotine", 6.75, -5.75, 180),
        p("stove", "stove", 7.2, -12.2, -90), p("cushion", "cushion", 6.95, -13.35), p("apron", "apron", -7.82, -6.6, 90), p("rag_bin", "rag_bin", -1.05, -14.0),
        *[p(f"pendant_{i}", "pendant", x, z, 0, 4.1) for i, (x, z) in enumerate(((-5.9, -13.6), (-3.3, -13.7), (-1.4, -11.4), (2.4, -13.8), (4.9, -11.3), (-5.2, -10.9), (-5.0, -6.2), (.2, -6.4)))],
        *[p("print_" + name, "print", x, z, yaw, y, picture=name, long=long) for name, x, z, yaw, y, long in PICTURES],
        d("desk", -5.32, -14.12, -8, .762), d("frame", -2.78, -14.43, 0, 1.33, standing=True), d("press", -2.45, -11.83, 12, .735), d("sewing", 2.2, -14.2, 6, TOP + .013), d("glue", 5.18, -14.42, -14, TOP), d("island", 4.95, -11.95, 4, TOP),
        d("marbling", -5.72, -11.5, 10, .872), d("guillotine", 6.75, -6.16, 180, 1.35, standing=True), d("cards", -4.5, -5.75, 170, TOP), d("rules", -7.838, -9.05, 90, 1.95, standing=True, fixed=True), d("stove", 7.835, -11.75, -90, 1.6, standing=True),
    ]
    lights = [glow(f"bindery_lamp_{i}", x, z, 2.7, .8, 4.5) for i, (x, z) in enumerate(((-5.9, -13.6), (-3.3, -13.7), (-1.4, -11.4), (2.4, -13.8), (4.9, -11.3), (-5.2, -10.9), (-5.0, -6.2), (.2, -6.4), (5.6, -6.3)))]
    return {"props": props, "lights": lights}


VIEWS = [{"name": n, "level": 28, "at": [x, y, z], "yaw": yaw, "pitch": pitch} for n, x, y, z, yaw, pitch in (
    ("west", -7.2, 1.67, -7.6, -40, -8), ("east", 7.2, 1.67, -7.6, 40, -8), ("press", -1.0, 1.67, -9.6, -12, -14), ("press_side", -3.4, 1.6, -10.4, -65, -10), ("desk", -5.6, 1.67, -12.3, 5, -14), ("frame", -3.3, 1.67, -12.9, 5, -18), ("bench", 2.6, 1.67, -12.75, 0, -20),
    ("nip", 4.7, 1.67, -12.9, 0, -20), ("island", 4.6, 1.67, -9.6, 0, -18), ("shears", 2.3, 1.67, -10.2, 0, -20), ("marbling", -5.2, 1.67, -9.7, 0, -26), ("west_wall", -5.2, 1.67, -12.4, 90, 2), ("cards", -4.1, 1.67, -7.4, 180, -8), ("south", 2.6, 1.67, -8.4, 180, -4), ("stove", 5.4, 1.67, -10.6, -45, -10), ("guillotine", 6.2, 1.67, -8.0, 190, -10))]
