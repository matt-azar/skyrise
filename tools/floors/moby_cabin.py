"""The captain's cabin, the mess and the mates' rooms, on level 54. Still parts are here. What moves is in
game/props/moby/cabin_*.gd. Plan: Ahab's own room is the northwest corner of the cabin, z 5 to 8, and
the pantry is the northwest corner of the mess. The mates' rooms are north of a passage at z 3.85 to 5.
"""
import random

import moby_hold as hold
from moby_kit import *

GOLD, STEEL, LEAD = "#a8874a r0.35 m0.9", "#54585b r0.35 m0.85", "#5d6266 r0.7 m0.4"
TIMBER_LOOSE, BEAM_LOOSE, WORN = TIMBER + "_loose", BEAM + "_loose", BOARD + "_loose" # WORN is for cupboards
MAHOGANY, EBONY, LINEN, BLANKET = "#3d2115 r0.5", "#1d1512 r0.4", "#c9bd9f r0.95", "#4d5560 r0.95"
CUSHION, CLOTH = "moby_cabin_leather", "moby_cabin_floorcloth"
BOOKS = ["#5b4630 r0.8", "#4a2a22 r0.8", "#6a5a40 r0.85", "#33382f r0.8"]
HIGH = 2.75
PROPS = {}


def turned_leg(h, x, z, mat, r=0.045, y=0):
    return lathe([[r * .7, 0], [r, .02], [r * .75, .05], [r * .6, .09], [r * .95, h * .3], [r * .62, h * .55], [r * .9, h * .66], [r * .6, h * .72], [r * 1.05, h * .8], [r * 1.05, h]], x, y, z, mat, sides=12)


def across(k, r, mat, x, y, z, long, yaw=0): # A bar lying down
    return cyl(2 * r, long, x, y - long / 2, z, mat, turn=[0, 0, 90] if not yaw else [90, 0, 0])


def books(x0, x1, y, z, seed, deep=.2, tall=.27):
    r = random.Random(seed); out = []; x = x0
    while x < x1 - .02:
        w = r.uniform(.028, .062); h = tall * r.uniform(.74, 1); lean = r.choice([0, 0, 0, 0, 5])
        if x + w > x1: break
        out += [b(w, h, deep * r.uniform(.85, 1), x + w / 2, y, z, r.choice(BOOKS), turn=[0, 0, -lean] if lean else None)]
        if r.random() < .6: out += [b(w * .8, h * .16, .004, x + w / 2, y + h * .62, z + deep * .5, "#c9b98f r0.9", turn=[0, 0, -lean] if lean else None)]
        x += w + .003 + (.02 if lean else 0)
    return out


# --- Bulkheads: upright boards between heavy posts, with a sill below and a shelf clamp under the beams.
# `gaps` are doors, and `skip` is where something hangs that a post would run into. `dado` is for the captain.
def bulkhead(L, gaps=(), skip=(), dado=False, gear=()):
    parts, spans, x = [], [], -L / 2
    for a, c in gaps: # Posts and a head around the door
        parts += [b(.13, 2.2, .07, a - .045, 0, .035, BEAM, r=.01), b(.13, 2.2, .07, c + .045, 0, .035, BEAM, r=.01), b(c - a + .3, .16, .085, (a + c) / 2, 2.13, .042, BEAM, r=.01), *[cyl(.022, .012, q, y, .07, IRON, turn=[90, 0, 0]) for q in (a - .045, c + .045) for y in (.3, 1.1, 1.9)]]
    for a, c in sorted(gaps):
        if a - x > .05: spans.append((x, a - .11))
        x = c + .11
    if L / 2 - x > .05: spans.append((x, L / 2))
    for a, c in spans:
        w, m = c - a, (a + c) / 2
        if w < .06: continue
        parts += [b(w, .14, .06, m, 0, .03, BEAM), b(w, .13, .09, m, 2.4, .045, BEAM)]
        n = max(1, round(w / 1.15))
        for i in range(n + 1):
            q = min(max(a + i * w / n, a + .055), c - .055)
            if not any(u < q < v for u, v in skip): parts.append(b(.11, 2.28, .05, q, .13, .025, BEAM, r=.008))
        if dado: parts += [b(w, .055, .06, m, .88, .03, MAHOGANY, r=.012), b(w, .74, .018, m, .14, .009, BEAM)]
    return prop([*parts, *gear], merge=True)


PROPS["moby_cabin_panel_east"] = bulkhead(9.8, [(1.96, 3.04)], [(-1.2, .3), (1.2, 1.5), (3.1, 4.6)], True)
PROPS["moby_cabin_panel_north"] = bulkhead(3.7, [(-1.04, .04)], [(-1.85, -1.1)], True)
PROPS["moby_cabin_panel_state"] = bulkhead(3.5, dado=True)
PROPS["moby_cabin_panel_mess_east"] = bulkhead(9.8, [(2.36, 3.44)], [(-1.15, -.85)], gear=[
    b(2.6, .09, .03, -2.75, 1.72, .065, BEAM), *hold.hung(-3.6, 1.76, .2), *hold.hung(-3.05, 1.76, .17, TAR), *hold.block(-2.5, 1.84), *hold.block(-2.15, 1.84), *hold.hung(-1.75, 1.76, .16)])
PROPS["moby_cabin_panel_mess_west"] = bulkhead(6.9, [(-1.64, -.56)])
PROPS["moby_cabin_panel_mess_north"] = bulkhead(3.7, [(-1.56, -.48)])
PROPS["moby_cabin_panel_pantry"] = bulkhead(2.5, skip=[(-.5, -.2)])


# --- The ship's own side: her ribs, the ceiling planked over their feet, and a knee under each beam.
# This far aft she is full to the deck, so she comes in only a little at the foot.
def ship_side(cx, cz, wall_z, face, x0, x1, ribs, knees, deep=.34, gaps=()):
    parts, spans, x = [], [], x0
    for a, c in gaps:
        spans.append((x, a)); x = c
    spans.append((x, x1))
    for a, c in spans:
        parts += hold.side(a, c, wall_z, face, deep) + [b(c - a, .16, .1, (a + c) / 2, 2.38, wall_z - face * .05, BEAM)]
    parts += [hold.rib(x, wall_z, face, deep, 2.6, .19) for x in ribs]
    parts += [q for x in knees for q in hold.knee(x, wall_z, face, out=.62, down=.72)]
    return hold.frame(cx, cz, parts)


PROPS["moby_cabin_side_cabin"] = ship_side(-16.2, 14, 14.86, 1, -19.86, -12.56, [-19.6, -18.36, -17.1, -16.35, -15.6, -14.95, -13.62, -12.95], [-16.95, -15.35, -13.75])
PROPS["moby_cabin_side_mess"] = ship_side(-9.25, 14, 14.86, 1, -12.44, -6.06, [-11.2, -10.05, -9.25, -7.15, -6.4], [-9.45, -6.3])
PROPS["moby_cabin_side_rooms"] = ship_side(-13, 2, 1.38, -1, -19.9, -6.1, [-19.55, -18.7, -17.75, -16.65, -15.15, -13.45, -12.25, -11.35, -10.85, -9.15, -8.4, -6.35], [-19.2, -17.9, -12.1, -10.8], gaps=[(-10.62, -9.38)])


# --- Overhead: tarred beams from side to side, with carlings and ledges let in between them
def beams(xs, z0, z1, along=(), between=()):
    mid = (z0 + z1) / 2; parts = []
    for x in xs: parts += [b(.24, .22, z1 - z0, x, 2.53, mid, BEAM), b(.2, .02, z1 - z0, x, 2.512, mid, BEAM)]
    for a, c in between:
        parts += [b(c - a - .24, .13, .11, (a + c) / 2, 2.62, z, BEAM) for z in along]
        if c - a > 1.2: parts.append(b(.09, .08, z1 - z0, (a + c) / 2, 2.67, mid, BEAM))
    return prop(parts, merge=True)


PROPS["moby_cabin_beams_cabin"] = beams([-1.95], -2.92, 3.88)
PROPS["moby_cabin_beams_cabin_long"] = beams([1.25, -.35], -5.88, 3.88, (-4.6, -3.2, 1.9, 3.0), [(-.35, 1.25)])
PROPS["moby_cabin_beams_stern"] = beams([0, 1.4], -4.88, 4.88, (-1.0, .5, 2.6, 4.0), [(0, 1.4)])
PROPS["moby_cabin_beams_mess"] = beams([-2.45, -.2, 1.75, 2.95], -4.88, 4.88, (-3.4, 1.9, 3.4), [(-2.45, -.2), (-.2, 1.75), (1.75, 2.95)])
PROPS["moby_cabin_beams_rooms"] = prop([b(.2, .19, 3.6, x, 2.56, 0, BEAM) for x in (-6.2, -4.9, -3.6, -2.4, -.7, .9, 2.2, 3.6, 5.0, 6.3)], merge=True)

# --- Gear slung and stowed about the mess
def slung(): # Spare lances and boathooks under the beams
    out = [tube([[x, .13, -.3], [x, 0, -.27], [x, -.03, 0], [x, 0, .27], [x, .13, .3]], .012, ROPE) for x in (-2.0, 0, 1.6)]
    for i, (z, r) in enumerate(((-.2, .02), (-.1, .018), (.02, .021), (.13, .018), (.22, .02))):
        out.append(cyl(2 * r, 4.3, -.1 + .06 * (i % 3), -2.15 + r, z, OAK if i % 2 else PINE, turn=[0, 0, 90]))
        out += [lathe([[r * 1.2, 0], [.008, .22], [.006, .7], [.022, .74], [.014, .82], [0, .9]], 1.98 + .06 * (i % 3), 0 + r, z, "#7d8082 r0.4 m0.8", sides=8, turn=[0, 0, -90])] if i < 4 else []
    return prop(out, merge=True)


PROPS["moby_cabin_slung"] = slung()
PROPS["moby_cabin_stores_hung"] = prop([*[cyl(.016, .1, x, -.06, 0, IRON) for x in (-.42, -.2, .3)], *[tube([[x, .02, 0], [x, -.12, 0]], .006, ROPE) for x in (-.42, -.2, .3)]], models=[model("food_onion_braid", -.42, -.1, 0, 20), model("food_onion_braid", -.2, -.1, .02, 160, .85), model("food_ham", .3, -.1, 0, 40)], merge=True)
PROPS["moby_cabin_harness_cask"] = prop([lathe([[.34, 0], [.33, .3], [.29, .62], [.27, .8], [.24, .8], [.23, .7]], 0, 0, 0, TIMBER_LOOSE, sides=22), *[lathe([[k, 0], [k + .012, .002], [k + .01, .045], [k - .002, .047]], 0, y, 0, "#8a7038 r0.45 m0.8", sides=22) for y, k in ((.06, .337), (.4, .318), (.7, .28))], cyl(.52, .035, 0, .79, 0, BEAM_LOOSE), b(.09, .03, .34, 0, .825, 0, BEAM_LOOSE, r=.008), hit(.58, .82, .58, 0, 0, 0)], script="moby/cabin_look")
PROPS["moby_cabin_mess_oilskins"] = prop([b(1.5, .09, .03, 0, 1.72, .07, BEAM), *[cyl(.022, .1, x, 1.72, .12, BEAM, turn=[70, 0, 0]) for x in (-.55, -.05, .45)]], script="moby/cabin_look", merge=True,
    models=[model("moby_oilskins", -.55, 1.735, .13, 5, only=["Ochre"]), model("moby_oilskins", -.05, 1.735, .13, -4, only=["Yellow"]), model("moby_oilskins", .45, 1.79, .12, only=["Hat"]), model("moby_shoes", .42, 0, .24, -14, only=["TallBoots"])])


# --- The stern: transom lockers with tooled cushions, pilasters and a carved cove
def transom():
    L, parts = 6.76, []
    parts += [s(L, .4, .6, 0, 0, .3, WORN), b(L, .05, .66, 0, .39, .33, MAHOGANY, r=.012), b(L, .1, .02, 0, 0, .605, MAHOGANY)]
    parts.append(b(L, .36, .03, 0, .48, .015, "#2a120e r0.6"))
    for i in range(5):
        x = (i - 2) * L / 5
        parts += [b(L / 5 - .02, .13, .6, x, .435, .34, CUSHION, r=.045), b(L / 5 - .04, .34, .13, x, .5, .075, CUSHION, r=.05, turn=[-9, 0, 0])]
        if i != 2:
            parts += [b(1.0, .24, .02, x, .1, .605, WORN, r=.008), b(.05, .02, .02, x, .27, .625, GOLD, r=.006)]
    for i in range(5):
        x = [3.32, 1.48, -.52, -2.52, -3.32][i] # Between the windows
        w = .3 if 0 < i < 4 else .12
        parts += [b(w, 1.7, .07, x, .84, .035, WORN, r=.01), b(w + .05, .07, .1, x, 2.13, .05, WORN, r=.015), b(w + .05, .06, .1, x, .82, .05, WORN, r=.015)]
        if 0 < i < 4: # A sperm whale's tooth inlaid in each, and a carved rope
            parts += [b(.14, 1.1, .02, x, .96, .07, MAHOGANY, r=.008), lathe([[0, 0], [.022, .03], [.03, .1], [.026, .17], [.012, .24], [0, .27]], x, 1.4, .085, BONE, sides=10)]
    parts += [b(L, .1, .13, 0, 2.2, .065, WORN, r=.02), b(L, .16, .06, 0, 2.3, .03, WORN), tube([[-L / 2 + .02, 0, 0], [L / 2 - .02, 0, 0]], .022, MAHOGANY, 0, 2.38, .07), b(L, .05, .2, 0, .8, .1, MAHOGANY, r=.012)]
    # What is left lying: a folded coat, a slouched hat, a rolled chart
    parts += [cyl(.05, .7, 2.6, .24, .4, PAPER, turn=[0, 0, 90]), cyl(.046, .62, 2.55, .3, .46, "#cbb98d r0.95", turn=[0, 8, 90])]
    return prop(parts, models=[model("moby_clothes", -2.6, .555, .36, 12, only=["Coat"]), model("moby_hats", -2.55, .685, .36, 40, only=["Slouched"])], seats=[{"at": [rn((i - 2) * L / 5), .565, .38], "size": [1.4, .95, .62]} for i in range(5)])


PROPS["moby_cabin_transom"] = transom()
PROPS["moby_cabin_transom_locker"] = prop([], script="moby/cabin_opens")
PROPS["moby_cabin_stern_window"] = prop([], script="moby/cabin_window")
PROPS["moby_cabin_white"] = prop([], script="moby/cabin_white")
PROPS["moby_cabin_blind_door"] = prop([], script="moby/cabin_doorway")
PROPS["moby_cabin_curtain"] = prop([], script="moby/cabin_curtain")
PROPS["moby_cabin_floorcloth"] = prop([b(4.3, .008, 5.0, 0, 0, 0, CLOTH), b(4.42, .006, 5.12, 0, 0, 0, "#7a6a4c r0.95")])


# --- The table, screwed down, ivory let into its edge
def chart_table():
    parts = [s(2.1, .045, 1.24, 0, .735, 0, MAHOGANY, r=.012), b(1.9, .1, 1.04, 0, .64, 0, MAHOGANY), b(1.99, .0015, .012, 0, .78, .56, BONE), b(1.99, .0015, .012, 0, .78, -.56, BONE), b(.012, .0015, 1.12, .99, .78, 0, BONE), b(.012, .0015, 1.12, -.99, .78, 0, BONE), hit(1.7, .74, .9, 0, 0, 0)]
    for x in (-.86, .86):
        for z in (-.44, .44):
            parts += [turned_leg(.64, x, z, MAHOGANY, .055), cyl(.17, .014, x, 0, z, GOLD)] + [cyl(.022, .01, x + .062 * math.cos(a), .014, z + .062 * math.sin(a), STEEL) for a in (.8, 2.4, 3.9, 5.5)]
    parts += [b(1.72, .04, .05, 0, .16, .44, MAHOGANY), b(1.72, .04, .05, 0, .16, -.44, MAHOGANY), b(.05, .04, .86, .86, .16, 0, MAHOGANY), b(.05, .04, .86, -.86, .16, 0, MAHOGANY)]
    # Holding the corners down: a tooth, a lead, a mug, and log-books
    parts += [lathe([[0, 0], [.034, .01], [.04, .05], [.034, .1], [.018, .15], [0, .17]], -.8, .79, -.37, BONE, sides=14, turn=[0, 40, 78]), lathe([[0, 0], [.03, 0], [.034, .02], [.02, .16], [.012, .17], [0, .17]], .79, .757, -.36, LEAD, sides=10, turn=[90, 60, 0]),
              lathe([[0, 0], [.04, 0], [.043, .01], [.038, .1], [.035, .1], [.036, .015], [0, .012]], .8, .805, .3, PEWTER, sides=16), tube([[.036, .02, 0], [.066, .03, 0], [.066, .075, 0], [.036, .085, 0]], .005, PEWTER, .8, .805, .3)]
    for i, (w, h, d, t) in enumerate(((.24, .036, .32, 6), (.22, .03, .3, -9), (.23, .042, .31, 3), (.2, .028, .28, 14))):
        y = .78 + sum((.036, .03, .042, .028)[:i])
        parts += [b(w, h, d, -.95 + .005 * i, y, -.3, BOOKS[i], turn=[0, t, 0]), b(w - .008, h - .01, d - .006, -.945 + .005 * i, y + .005, -.297, PAPER, turn=[0, t, 0])]
    return prop(parts, script="moby/cabin_chart")


PROPS["moby_cabin_chart_table"] = chart_table()
PROPS["moby_cabin_lamp"] = prop([], script="moby/cabin_lamp")
PROPS["moby_cabin_telltale"] = prop([], script="moby/cabin_telltale")
PROPS["moby_cabin_chair"] = prop([
    cyl(.34, .02, 0, 0, 0, IRON), *[cyl(.03, .012, .13 * math.cos(a), .02, .13 * math.sin(a), STEEL) for a in (.4, 1.45, 2.5, 3.54, 4.6, 5.63)], lathe([[.06, 0], [.045, .05], [.035, .2], [.045, .34], [.12, .39], [.12, .4]], 0, .02, 0, IRON, sides=12),
    s(.52, .05, .5, 0, .41, 0, MAHOGANY, r=.02), b(.46, .035, .43, 0, .45, .01, CUSHION, r=.017), tube([[-.26, .46, .18], [-.29, .68, .16], [-.29, .7, -.02], [-.24, .72, -.2], [0, .74, -.27], [.24, .72, -.2], [.29, .7, -.02], [.29, .68, .16], [.26, .46, .18]], .02, MAHOGANY),
    *[cyl(.022, .3 + .04 * math.cos(x * 4), x, .44, -.17 - .09 * math.cos(x * 5.5), MAHOGANY, turn=[-6, 0, -x * 14]) for x in (-.2, -.1, 0, .1, .2)], tube([[-.23, .71, -.21], [-.21, .98, -.27], [0, 1.02, -.32], [.21, .98, -.27], [.23, .71, -.21]], .02, MAHOGANY), b(.34, .16, .02, 0, .84, -.31, MAHOGANY, r=.008),
    b(.2, .0015, .1, -.02, .4855, .16, "#2a1510 r0.5"), hit(.5, .5, .5, 0, 0, 0),
], script="moby/cabin_chair", seats=[{"at": [0, .485, .02], "size": [.6, 1.0, .6]}])
PROPS["moby_cabin_stool"] = prop([ # “That tripod of bones”
    *[tube([[.21 * math.sin(a), 0, .21 * math.cos(a)], [.13 * math.sin(a), .2, .13 * math.cos(a)], [.13 * math.sin(a), .33, .13 * math.cos(a)], [.09 * math.sin(a), .43, .09 * math.cos(a)]], .02, BONE) for a in (0, 2.094, 4.189)], *[sph(.055, .045, .055, .21 * math.sin(a), 0, .21 * math.cos(a), BONE, sides=10) for a in (0, 2.094, 4.189)],
    lathe([[0, 0], [.15, .005], [.185, .02], [.18, .045], [.1, .035], [0, .03]], 0, .42, 0, BONE), hit(.34, .45, .34, 0, 0, 0)], seats=[{"at": [0, .46, 0], "size": [.45, .8, .45]}])


# --- The log's desk
def sloped(y, z, a=18.9): return dict(turn=[a, 0, 0])


PROPS["moby_cabin_log_desk"] = prop([
    s(.92, .84, .5, 0, 0, 0, MAHOGANY, r=.01), b(.96, .05, .54, 0, 0, 0, MAHOGANY), *[b(.4, .3, .015, x, y, .252, "#532a1a r0.45", r=.007) for x in (-.22, .22) for y in (.1, .47)], *[cyl(.022, .02, x, y, .26, GOLD, turn=[90, 0, 0]) for x in (-.06, .06) for y in (.25, .62)],
    b(.94, .03, .6, 0, .955, .02, MAHOGANY, r=.008, **sloped(0, 0)), prism([[-.25, 0], [.25, 0], [.25, .0], [-.25, .2]], .9, 0, .82, 0, MAHOGANY, turn=[0, -90, 0]), b(.94, .035, .02, 0, .85, .31, MAHOGANY, **sloped(0, 0)), b(.9, .02, .1, 0, 1.075, -.26, MAHOGANY, r=.006),
    lathe([[0, 0], [.045, 0], [.05, .01], [.03, .05], [.018, .055], [.014, .05], [0, .03]], .3, 1.095, -.26, PEWTER, sides=14), tube([[0, 0, 0], [.03, .1, .01], [.09, .2, .0]], .0022, "#ddd5c0 r0.8", .3, 1.13, -.26), prism([[.02, .06], [.06, .12], [.105, .21], [.1, .22], [.05, .15], [.012, .07]], .002, .3, 1.13, -.258, "#ddd5c0 r0.9"),
    lathe([[0, 0], [.024, 0], [.026, .04], [.014, .06], [0, .06]], .2, 1.095, -.26, "#a8987a r0.8", sides=12), cyl(.05, .1, -.3, 1.095, -.26, "#26282a r0.6 m0.6"), cyl(.024, .1, -.3, 1.12, -.26, "#e6dcc0 r0.5 g0.1"),
], script="moby/cabin_log")


# --- Along the walls
def old_logs():
    parts = [s(1.3, .07, .3, 0, 0, .15, MAHOGANY), b(1.3, .05, .32, 0, 2.02, .16, MAHOGANY, r=.012), b(1.24, 2.0, .015, 0, .05, .012, MAHOGANY), b(.04, 2.0, .29, -.63, .05, .145, MAHOGANY), b(.04, 2.0, .29, .63, .05, .145, MAHOGANY), hit(1.3, 2.05, .3, 0, 0, .15)]
    for i in range(5):
        y = .07 + i * .39
        parts += [b(1.24, .025, .28, 0, y - .02, .145, MAHOGANY), b(1.24, .018, .012, 0, y + .1, .292, GOLD)] # The bar that keeps them in when she rolls
        parts += books(-.6, .6 - (.24 if i in (1, 3) else 0), y + .006, .14, 40 + i)
    parts += [cyl(.045, .24, .47, .47, .13, PAPER, turn=[0, 0, 0]), cyl(.04, .27, .53, .47, .16, "#cbb98d r0.95"), b(.18, .1, .14, .48, 1.25, .14, "#4a2416 r0.45", r=.01), sph(.1, .09, .09, .48, 1.35, .14, BONE)]
    return prop(parts, script="moby/cabin_look")


PROPS["moby_cabin_old_logs"] = old_logs()
PROPS["moby_cabin_barometer"] = prop([b(.17, 1.25, .045, 0, .9, .023, MAHOGANY, r=.006)], script="moby/cabin_barometer")
PROPS["moby_cabin_trumpet"] = prop([b(.12, .2, .02, 0, 1.58, .01, MAHOGANY, r=.008)], script="moby/cabin_trumpet")
PROPS["moby_cabin_legs"] = prop([s(.66, .06, .2, 0, .44, .11, BEAM), *[b(.03, .1, .2, x, .34, .1, BEAM) for x in (-.26, .26)], b(.66, .09, .03, 0, .98, .015, BEAM), b(.66, .035, .02, 0, 1.0, .235, BEAM), *[b(.025, .035, .22, x, 1.0, .12, BEAM) for x in (-.317, -.14, 0, .14, .317)]], script="moby/cabin_legs")


def musket(x, tilt=0): # The two that stay
    return [b(.036, .4, .075, x, .1, .112, "#3a2114 r0.5", r=.012, turn=[-5, 0, 0]), b(.032, .75, .034, x, .46, .096, "#3a2114 r0.5", r=.01), cyl(.02, .98, x, .52, .114, STEEL), b(.008, .12, .03, x + .02, .48, .106, STEEL), *[b(.036, .014, .042, x, y, .102, GOLD) for y in (.72, .96, 1.16)]]


PROPS["moby_cabin_muskets"] = prop([s(.62, .09, .2, 0, 0, .1, BEAM, r=.01), b(.62, .07, .03, 0, 1.0, .015, BEAM), b(.62, .05, .025, 0, 1.0, .15, BEAM), *[b(.03, .05, .15, x, 1.0, .08, BEAM) for x in (-.29, -.18, 0, .17, .29)], *musket(-.24), *musket(-.09), *musket(.23),
    cyl(.016, .3, .29, .1, .17, "#26282a r0.6 m0.6"), b(.14, .06, .08, -.2, 1.22, .05, "#3a2418 r0.6", r=.012), b(.1, .012, .05, -.2, 1.28, .05, "#3a2418 r0.6")], script="moby/cabin_musket")
PROPS["moby_cabin_quadrant_shelf"] = prop([b(.62, .035, .34, 0, .985, .17, MAHOGANY, r=.008), *[prism([[0, 0], [.03, 0], [.25, .22], [.25, .25], [0, .25]], .03, x, .735, .0, MAHOGANY, turn=[0, -90, 0]) for x in (-.22, .22)], b(.6, .04, .012, 0, 1.02, .33, MAHOGANY), hit(.6, .1, .34, 0, .96, .17), b(.36, .003, .29, -.1, 1.02, .165, "#3d4a38 r0.95"),
    b(.11, .09, .11, .23, 1.02, .1, MAHOGANY, r=.006), cyl(.075, .012, .23, 1.11, .1, GOLD), cyl(.062, .002, .23, 1.1225, .1, "#e6dcc0 r0.6 g0.1"), b(.003, .002, .024, .23, 1.1245, .09, EBONY)], script="moby/cabin_quadrant")
PROPS["moby_cabin_bucket"] = prop([lathe([[0, .01], [.1, 0], [.105, .01], [.135, .32], [.142, .33], [.128, .33], [.1, .03], [0, .02]], 0, 0, 0, "#4a3020 r0.7"), lathe([[.107, .04], [.112, .042], [.113, .062], [.109, .06]], 0, 0, 0, GOLD), lathe([[.128, .25], [.134, .252], [.136, .272], [.131, .27]], 0, 0, 0, GOLD), cyl(.24, .004, 0, .265, 0, "#16242a r0.06"),
    tube([[-.135, .31, 0], [-.12, .43, .03], [0, .49, .05], [.12, .43, .03], [.135, .31, 0]], .008, ROPE), hit(.27, .33, .27, 0, 0, 0)], script="moby/cabin_pipe")


def chest(w=.95, h=.4, d=.46, paint=TIMBER_LOOSE, inside=()):
    p = [b(w, .03, d, 0, .03, 0, paint), s(w, h, .025, 0, .03, d / 2 - .0125, paint), s(w, h, .025, 0, .03, -d / 2 + .0125, paint), s(.025, h, d, -w / 2 + .0125, .03, 0, paint), s(.025, h, d, w / 2 - .0125, .03, 0, paint), b(w + .03, .06, d + .03, 0, 0, 0, BEAM_LOOSE), hit(w, h, d, 0, 0, 0)]
    for x in (-w / 2 - .012, w / 2 + .012): # Beckets of fancy ropework
        p += [b(.03, .06, .16, x, h * .62, 0, BEAM_LOOSE), tube([[0, 0, -.06], [math.copysign(.05, x), -.05, -.03], [math.copysign(.05, x), -.05, .03], [0, 0, .06]], .011, ROPE, x, h * .7, 0)]
    return p + list(inside)


PROPS["moby_cabin_chest"] = prop(chest(inside=[b(.86, .12, .38, 0, .06, 0, "#2c2f36 r0.95", r=.04), b(.34, .06, .28, -.22, .18, 0, LINEN, r=.025), b(.2, .1, .14, .22, .18, .05, "#3a2418 r0.6", r=.01), tube([[0, 0, 0], [.08, .01, .06], [.16, 0, 0], [.22, .02, .06]], .012, "#7d3a34 r0.95", -.02, .2, -.1),
    b(.13, .015, .1, .1, .19, -.1, PAPER, turn=[0, 20, 0]), lathe([[0, 0], [.028, 0], [.02, .02], [.024, .06], [0, .08]], .32, .18, -.1, BONE, sides=10)]), script="moby/cabin_opens")
PROPS["moby_cabin_chest_red"] = prop(chest(.8, .36, .42, RED, [b(.7, .1, .34, 0, .06, 0, "#5a5346 r0.95", r=.04), b(.2, .03, .16, .1, .17, 0, PAPER, turn=[0, 12, 0])]), script="moby/cabin_opens")

# --- Ahab's stateroom
PROPS["moby_cabin_cot"] = prop([hit(1.8, .1, .7, 0, .58, 0)], script="moby/cabin_bunk")
PROPS["moby_cabin_washstand"] = prop([
    s(.62, .04, .42, 0, .74, .21, MAHOGANY, r=.01), b(.62, .16, .02, 0, .78, .01, MAHOGANY, r=.008), *[turned_leg(.74, x, z, MAHOGANY, .028) for x in (-.27, .27) for z in (.05, .37)], b(.56, .03, .36, 0, .22, .21, MAHOGANY), b(.58, .1, .38, 0, .64, .21, MAHOGANY), hit(.62, .75, .42, 0, 0, .21),
    lathe([[0, .012], [.06, .01], [.13, .05], [.17, .085], [.175, .09], [.17, .092], [.125, .06], [.05, .02], [0, .018]], -.04, .782, .22, "#c9c2ae r0.3"), cyl(.25, .003, -.04, .832, .22, "#8fa0a2 r0.05"), lathe([[0, 0], [.07, 0], [.105, .06], [.1, .14], [.055, .22], [.06, .28], [.075, .3], [.06, .29], [.045, .23], [0, .2]], .02, .25, .2, "#c9c2ae r0.3"), tube([[.09, .08, 0], [.15, .12, 0], [.14, .22, 0], [.06, .25, 0]], .009, "#c9c2ae r0.3", .02, .25, .2),
    b(.12, .025, .05, .23, .78, .1, "#3a2418 r0.6", r=.005), b(.05, .02, .03, .23, .78, .3, "#cfc6a8 r0.5", r=.008), # An empty razor case, and soap
    b(.36, .46, .02, 0, 1.24, .02, MAHOGANY, r=.008), b(.3, .4, .006, 0, 1.27, .032, "#5b4a36 r0.95"), cyl(.02, .02, 0, 1.72, .015, GOLD, turn=[90, 0, 0]), # The looking-glass, turned to the wall
], script="moby/cabin_look")
PROPS["moby_cabin_wall_lamp"] = prop([b(.08, .16, .02, 0, 1.62, .01, MAHOGANY, r=.008), tube([[0, 1.68, .02], [0, 1.66, .1], [0, 1.7, .13]], .007, PEWTER), tube([[0, 1.75, .02], [0, 1.9, .025], [0, 1.95, .06], [0, 1.935, .13]], .004, PEWTER), lathe([[0, 0], [.026, .004], [.045, .03], [.044, .055], [.02, .07], [.012, .09], [0, .09]], 0, 1.69, .13, PEWTER, sides=14), lathe([[.05, .22], [.052, .225], [.02, .25], [0, .25]], 0, 1.69, .13, PEWTER, sides=14)], script="moby/cabin_look")
PROPS["moby_cabin_oilskins"] = prop([b(1.5, .09, .025, 0, 1.72, .012, BEAM), *[cyl(.022, .1, x, 1.72, .07, BEAM, turn=[70, 0, 0]) for x in (-.6, -.2, .2, .6)]], script="moby/cabin_look", merge=True,
    models=[model("moby_oilskins", -.6, 1.735, .08, 4, only=["Yellow"]), model("moby_oilskins", .2, 1.735, .08, -5, only=["Black"]), model("moby_oilskins", .6, 1.735, .08, 3, only=["Ochre"]), model("moby_oilskins", -.2, 1.79, .06, only=["Hat"]),
        model("moby_shoes", -.47, 0, .2, 6, only=["TallBoots"]), model("moby_shoes", .17, 0, .19, -9, only=["TallBoots"])])


# --- The mates
def bunk(L, D, cover, wall, lee=.16):
    top = .56
    p = [s(L, .42, D, 0, 0, 0, wall), b(L + .02, .05, D + .02, 0, .4, 0, BEAM_LOOSE, r=.01), s(L, lee + .1, .035, 0, .42, D / 2 - .017, BEAM_LOOSE, r=.012), b(L - .06, .12, D - .09, 0, .44, -.01, "#8d8468 r0.95", r=.04), b(L * .72, .05, D - .1, L * .12, .535, -.01, cover, r=.02), b(L * .1, .055, D - .09, -L * .235, .537, -.01, LINEN, r=.024), b(.32, .1, D - .2, -L / 2 + .2, .55, -.01, LINEN, r=.045)]
    for x in (-L / 4, L / 4): p += [b(L / 2 - .12, .24, .015, x, .1, D / 2 + .006, wall, r=.006), cyl(.022, .02, x, .22, D / 2 + .02, GOLD, turn=[90, 0, 0])]
    return p


PROPS["moby_cabin_bunk_starbuck"] = prop(bunk(1.9, .78, BLANKET, WORN), script="moby/cabin_bunk")
PROPS["moby_cabin_bunk_stubb"] = prop(bunk(1.9, .78, "#6b3a2c r0.95", WORN) + [b(.5, .06, .3, .5, .575, .06, "#8a6a3c r0.95", r=.028, turn=[0, 22, 4]), b(.34, .05, .26, .28, .58, -.12, "#3f4a44 r0.95", r=.024, turn=[0, -31, -5])], script="moby/cabin_bunk")
PROPS["moby_cabin_bunk_flask"] = prop(bunk(1.62, .72, "#575238 r0.95", WORN) + [b(.02 + .012 * (i % 3), .008, .014, -.3 + .062 * i, .588, .12 + .06 * math.sin(i * 2.1), "#b99a68 r0.95", turn=[0, i * 50, 0]) for i in range(12)], script="moby/cabin_bunk")
PROPS["moby_cabin_desk"] = prop([
    s(.95, .035, .5, 0, .72, .25, MAHOGANY, r=.008), *[turned_leg(.72, x, z, MAHOGANY, .03) for x in (-.42, .42) for z in (.06, .44)], b(.86, .1, .42, 0, .62, .25, MAHOGANY), hit(.92, .72, .46, 0, 0, .25), b(.95, .2, .02, 0, .755, .012, MAHOGANY), b(.95, .018, .13, 0, .94, .07, MAHOGANY), *books(-.4, .02, .958, .07, 7, .12, .19),
    b(.09, .012, .06, .33, .755, .14, EBONY, r=.004), lathe([[0, 0], [.03, 0], [.034, .008], [.022, .04], [0, .036]], .33, .767, .14, PEWTER, sides=12), tube([[0, 0, 0], [.03, .09, -.01], [.07, .17, -.02]], .002, "#ddd5c0 r0.8", .33, .79, .14),
    lathe([[0, 0], [.05, .004], [.05, .012], [.014, .02], [.012, .06], [.018, .07], [0, .07]], -.36, .755, .16, PEWTER, sides=14), cyl(.02, .09, -.36, .82, .16, "#e6dcc0 r0.5 g0.15")], script="moby/cabin_look")
PROPS["moby_cabin_side_chair"] = prop([*[cyl(.032, .44, x, 0, z, BEAM_LOOSE) for x in (-.18, .18) for z in (-.17, .17)], s(.43, .035, .41, 0, .43, 0, BEAM_LOOSE, r=.012), *[cyl(.026, .48, x, .45, -.18, BEAM_LOOSE, turn=[-7, 0, 0]) for x in (-.17, 0, .17)], b(.42, .08, .025, 0, .86, -.225, BEAM_LOOSE, r=.01, turn=[-7, 0, 0]), *[across(0, .011, BEAM_LOOSE, 0, .2, z, .36) for z in (-.17, .17)], hit(.4, .45, .4, 0, 0, 0)],
    seats=[{"at": [0, .468, .02], "size": [.48, .95, .48]}])
PROPS["moby_cabin_boys_drawing"] = prop([b(.24, .19, .012, 0, 1.36, .008, BEAM_LOOSE), b(.21, .16, .003, 0, 1.375, .0155, PAPER), prism([[-.1, 0], [-.04, .03], [.02, .055], [.06, .03], [.1, .01], [.1, 0]], .002, 0, 1.378, .018, "#6d7a4c r0.95"), b(.004, .024, .001, .016, 1.43, .019, INK := "#2b2a38 r0.9"), b(.012, .003, .001, .018, 1.444, .019, INK), sph(.009, .009, .002, .016, 1.452, .019, INK, sides=8),
    prism([[-.02, 0], [.02, 0], [.014, -.008 + .016], [-.014, .008]], .001, -.066, 1.44, .018, INK), b(.002, .022, .001, -.066, 1.448, .018, INK), prism([[0, 0], [.013, .003], [0, .02]], .001, -.064, 1.45, .018, "#c9c2ae r0.9")], script="moby/cabin_look")
PROPS["moby_cabin_stubbs_rack"] = prop([b(1.04, .28, .02, 0, 1.17, .01, "#b5ad98 r0.7", r=.008), b(1.04, .022, .1, 0, 1.285, .06, BEAM_LOOSE, r=.006), b(1.04, .03, .05, 0, 1.17, .035, BEAM_LOOSE), b(.05, .06, .05, .6, 1.27, .05, "#3a2418 r0.6", r=.01)], script="moby/cabin_pipes")
PROPS["moby_cabin_nightcap"] = prop([b(.06, .1, .02, 0, 1.62, .01, BEAM_LOOSE, r=.006), cyl(.018, .09, 0, 1.6, .06, BEAM_LOOSE, turn=[70, 0, 0])], script="moby/cabin_look", models=[model("moby_nightcap", 0, 1.665, .045)])
PROPS["moby_cabin_locker"] = prop([s(.6, .03, .4, 0, .82, .2, BEAM_LOOSE, r=.008), b(.58, .82, .02, 0, 0, .012, WORN), b(.025, .82, .38, -.28, 0, .2, WORN), b(.025, .82, .38, .28, 0, .2, WORN), b(.56, .12, .37, 0, 0, .2, WORN), b(.56, .02, .37, 0, .5, .2, WORN), hit(.6, .84, .4, 0, 0, .2),
    lathe([[0, 0], [.04, 0], [.043, .01], [.038, .1], [.035, .1], [.036, .015], [0, .012]], .12, .85, .16, PEWTER, sides=14), b(.16, .03, .11, -.1, .85, .18, "#5b4630 r0.8", r=.004, turn=[0, 15, 0]), cyl(.08, .16, .1, .14, .2, "#2c4034 r0.12"), b(.2, .12, .2, -.12, .13, .2, "#3a2418 r0.6", r=.02)], models=[model("moby_clothes", 0, .52, .2, only=["Red"])])
PROPS["moby_cabin_flasks_drawers"] = prop([s(.66, .04, .4, 0, .78, .2, BEAM_LOOSE, r=.008), b(.64, .78, .02, 0, 0, .012, WORN), b(.03, .78, .38, -.305, 0, .2, WORN), b(.03, .78, .38, .305, 0, .2, WORN), b(.62, .5, .37, 0, 0, .2, WORN), hit(.66, .8, .4, 0, 0, .2), b(.56, .02, .3, 0, .55, .2, WORN),
    lathe([[0, 0], [.045, 0], [.055, .02], [.05, .022], [0, .012]], -.06, .82, .22, "#cfc7b2 r0.3"), *[b(.012 + .008 * (i % 3), .006, .01, -.12 + .035 * i, .82, .1 + .03 * (i % 4), "#b99a68 r0.95", turn=[0, i * 40, 0]) for i in range(9)], cyl(.026, .19, .17, .75, .2, BONE, turn=[90, 30, 0])])
PROPS["moby_cabin_shoes"] = prop([], models=[model("moby_shoes", only=["Kicked"])])
PROPS["moby_cabin_medicine_chest"] = prop([
    s(.72, .86, .42, 0, 0, 0, WORN, r=.008), b(.76, .035, .46, 0, .86, 0, BEAM_LOOSE, r=.008), *[b(.32, .6, .015, x, .13, .212, WORN, r=.006) for x in (-.175, .175)], *[cyl(.022, .02, x, .45, .225, GOLD, turn=[90, 0, 0]) for x in (-.04, .04)],
    b(.62, .008, .32, 0, .895, 0, MAHOGANY), b(.62, .13, .018, 0, .895, -.155, MAHOGANY), b(.62, .07, .018, 0, .895, .155, MAHOGANY), b(.018, .13, .32, -.305, .895, 0, MAHOGANY), b(.018, .13, .32, .305, .895, 0, MAHOGANY), b(.58, .05, .12, 0, .903, -.085, "#3b2a3c r0.95"),
    b(.62, .3, .025, 0, 1.02, -.19, MAHOGANY, r=.008, turn=[-14, 0, 0]), b(.5, .2, .006, 0, 1.07, -.176, "#3b2a3c r0.95", turn=[-14, 0, 0]), hit(.72, 1.0, .42, 0, 0, 0)], script="moby/cabin_medicine")
PROPS["moby_cabin_slop_shelf"] = prop([*[b(1.1, .03, .28, 0, y, .14, BEAM_LOOSE) for y in (1.3, 1.72)], *[b(.03, .5, .26, x, 1.26, .13, BEAM_LOOSE) for x in (-.54, .54)]],
    models=[*[model("moby_clothes", -.35 + .35 * i, 1.33, .14, only=[one]) for i, one in enumerate(("Shirts", "Red", "Blue"))], *[model("moby_clothes", -.4 + .2 * i, 1.75, .14, (3, -4, 2, 5, -3)[i], only=[("RolledLinen", "RolledBrown")[i % 2]]) for i in range(5)]])


# --- The mess
def mess_table():
    p = [s(1.06, .045, 2.5, 0, .72, 0, TIMBER_LOOSE, r=.012), b(.88, .09, 2.3, 0, .63, 0, BEAM_LOOSE), *[turned_leg(.63, x, z, BEAM_LOOSE, .055) for x in (-.36, .36) for z in (-1.02, 0, 1.02)], *[cyl(.16, .014, x, 0, z, GOLD) for x in (-.36, .36) for z in (-1.02, 1.02)], b(1.0, .0015, .012, 0, .765, -1.2, BONE), b(1.0, .0015, .012, 0, .765, 1.2, BONE), b(.012, .0015, 2.4, .5, .765, 0, BONE), b(.012, .0015, 2.4, -.5, .765, 0, BONE), hit(.86, .74, 2.3, 0, 0, 0)]
    # The cutlery and the food are the script's
    plate = lambda x, z, m=PEWTER, k=1.0: lathe([[0, 0], [.08 * k, 0], [.095 * k, .007], [.1325 * k, .0135], [.1335 * k, .0165], [.131 * k, .018], [.127 * k, .0165], [.097 * k, .0105], [.086 * k, .0045], [0, .0045]], x, .765, z, m, sides=28)
    p += [plate(0, -.98, "#a5a7a8 r0.3 m0.9", 1.1), plate(-.36, -.62), plate(.36, -.62), plate(0, .98, PEWTER, .85), plate(-.36, .5, TIMBER_LOOSE), plate(.36, .5, TIMBER_LOOSE), plate(-.3, 1.02, TIMBER_LOOSE, .9)]
    for x, z, a in ((0, -.98, 180), (-.36, -.62, -90), (.36, -.62, 90), (0, .98, 0), (-.36, .5, -90), (.36, .5, 90)): # A tankard to each
        r = math.radians(a); c, q = math.cos(r), math.sin(r)
        at = lambda u, v, y: [x + u * c + v * q, y, z - u * q + v * c]
        m = "#a5a7a8 r0.3 m0.9" if z == -.98 else PEWTER
        cup = at(.2, -.13, .765)
        p += [lathe([[0, 0], [.040, 0], [.042, .004], [.038, .010], [.0365, .05], [.0385, .054], [.036, .058], [.033, .094], [.0355, .098], [.033, .099], [.030, .094], [.033, .014], [0, .010]], *cup, m, sides=20),
              tube([at(.2 + e, -.13, .765 + y) for e, y in ((.033, .084), (.050, .088), (.062, .076), (.064, .054), (.056, .034), (.036, .024))], .0042, m, sides=8)]
    p += [b(.006, .003, .05, .47, .766, .28, TAR)]
    # Benches for the mates, then the harpooneers. The captain's chair, and Flask's stool
    for x in (-.8, .8): p += [s(.3, .045, 1.66, x, .42, -.08, BEAM_LOOSE, r=.012), *[b(.24, .42, .05, x, 0, z, BEAM_LOOSE) for z in (-.75, .6)], b(.05, .06, 1.4, x, .22, -.08, BEAM_LOOSE)]
    p += [s(.5, .05, .46, 0, .42, -1.62, MAHOGANY, r=.02), *[turned_leg(.42, x, z, MAHOGANY, .03) for x in (-.2, .2) for z in (-1.8, -1.44)], *[cyl(.026, .56, x, .46, -1.82, MAHOGANY, turn=[8, 0, 0]) for x in (-.21, .21)], b(.46, .28, .02, 0, .72, -1.86, MAHOGANY, r=.008, turn=[8, 0, 0]), b(.42, .03, .38, 0, .465, -1.61, CUSHION, r=.014),
          s(.3, .035, .3, 0, .42, 1.58, BEAM_LOOSE, r=.01), *[cyl(.03, .42, x, 0, 1.58 + z, BEAM_LOOSE) for x in (-.11, .11) for z in (-.11, .11)],
          b(.62, .012, .5, -1.02, 0, 1.38, "#6a5a40 r0.95", r=.004, turn=[0, 35, 0]), b(.44, .05, .36, -1.02, .01, 1.38, "#574a30 r0.95", r=.024, turn=[0, 35, 0])]
    seats = [{"at": [0, .495, -1.6], "size": [.52, 1.0, .5]}, {"at": [-.8, .465, -.62], "yaw": 90, "size": [.7, .8, .4]}, {"at": [.8, .465, -.62], "yaw": -90, "size": [.7, .8, .4]}, {"at": [0, .455, 1.58], "yaw": 180, "size": [.36, .75, .36]},
             {"at": [-.8, .465, .46], "yaw": 90, "size": [.7, .8, .4]}, {"at": [.8, .465, .46], "yaw": -90, "size": [.7, .8, .4]}, {"at": [-1.02, .06, 1.38], "yaw": 145, "size": [.6, .3, .5]}]
    return prop(p, script="moby/cabin_table", seats=seats)


PROPS["moby_cabin_mess_table"] = mess_table()
PROPS["moby_cabin_mizzenmast"] = prop([s(.4, 2.75, .4, 0, 0, 0, "none"), cyl(.46, 2.75, 0, 0, 0, HULL), lathe([[.34, 0], [.34, .06], [.29, .1], [.24, .11]], 0, 0, 0, BEAM), lathe([[.24, 0], [.31, .02], [.31, .09], [.24, .1]], 0, 2.65, 0, BEAM), *[lathe([[.233, 0], [.245, .003], [.245, .05], [.233, .053]], 0, y, 0, IRON) for y in (.62, 2.1)],
    *[tube([[.236 * math.cos(a * .5), .0 + a * .0035, .236 * math.sin(a * .5)] for a in range(76)], .011, ROPE, 0, 1.0, 0, sides=6)]])
PROPS["moby_cabin_bell"] = prop([], script="moby/cabin_bell")
PROPS["moby_cabin_skylight"] = prop([ # Over the table, so a sailor on deck could get a peep at Flask
    *[b(1.5, .16, .06, 0, 2.58, z, WORN, r=.01) for z in (-.95, .95)], *[b(.06, .16, 1.9, x, 2.58, 0, WORN, r=.01) for x in (-.74, .74)], b(1.42, .01, 1.84, 0, 2.735, 0, "#5d7894 g0.55"), *[b(.03, .05, 1.84, x, 2.68, 0, WORN) for x in (-.36, 0, .36)], *[b(1.42, .05, .03, 0, 2.68, z, WORN) for z in (-.31, .31)],
    *[b(w, .02, d, x, 2.72, z, "#a9b7c4 r0.95 g0.35", r=.008) for x, z, w, d in ((-.54, -.62, .3, .5), (-.18, -.7, .3, .34), (.54, .6, .3, .56), (.18, .74, .3, .28), (-.54, .7, .3, .3), (.54, -.76, .3, .22))]])
PROPS["moby_cabin_sideboard"] = prop([
    s(1.5, .04, .44, 0, .86, .22, MAHOGANY, r=.01), b(1.46, .86, .4, 0, 0, .21, WORN, r=.006), *[b(.44, .56, .015, x, .1, .415, WORN, r=.006) for x in (-.48, 0, .48)], *[cyl(.022, .02, x, .4, .43, GOLD, turn=[90, 0, 0]) for x in (-.3, .18, .66)], *[b(1.5, .025, .16, 0, y, .08, MAHOGANY) for y in (1.3, 1.62)], *[b(.03, .85, .16, x, .9, .08, MAHOGANY) for x in (-.735, .735)], *[b(1.46, .02, .01, 0, y, .155, GOLD) for y in (1.37, 1.69)], hit(1.5, .88, .44, 0, 0, .22),
    *[lathe([[0, 0], [.09, .002], [.125, .012], [.126, .016], [.09, .008], [0, .008]], -.56 + .28 * i, y, .06, PEWTER, sides=18, turn=[78, 0, 0]) for i in range(5) for y in (1.425, 1.745)],
    lathe([[0, 0], [.075, 0], [.1, .05], [.1, .16], [.06, .22], [.055, .28], [.07, .3], [.06, .29], [.045, .23], [0, .2]], -.5, .9, .24, PEWTER, sides=18), tube([[.09, .06, 0], [.15, .1, 0], [.14, .22, 0], [.06, .26, 0]], .01, PEWTER, -.5, .9, .24), *[lathe([[0, 0], [.04, 0], [.043, .01], [.038, .1], [.035, .1], [.036, .015], [0, .012]], -.22 + .1 * i, .9, .2 + .04 * (i % 2), PEWTER, sides=12) for i in range(4)],
    b(.34, .05, .26, .5, .9, .22, TIMBER_LOOSE, r=.01), b(.02, .004, .2, .64, .952, .24, STEEL, turn=[0, 12, 0])], models=[model("food_loaf", .47, .95, .22, 12, .72)], script="moby/cabin_look")


def cask(r, h, mat=TIMBER_LOOSE, lid=True):
    bulge = [[r * .84, 0], [r * .93, h * .2], [r, h * .5], [r * .93, h * .8], [r * .84, h]]
    p = [lathe([[0, .02], *bulge, *([[r * .78, h], [r * .78, h - .03], [0, h - .03]] if lid else [[r * .78, h], [r * .8, h * .5], [0, h * .5]])], 0, 0, 0, mat, sides=20)]
    return p + [lathe([[k * r, 0], [k * r + .008, .002], [k * r * (1 + d) + .008, .04], [k * r * (1 + d), .042]], 0, y * h, 0, IRON, sides=20) for y, k, d in ((.03, .855, .02), (.24, .95, .015), (.66, .965, -.015), (.9, .885, -.02))]


PROPS["moby_cabin_beef_cask"] = prop([*cask(.3, .82, lid=False), cyl(.46, .01, 0, .52, 0, "#6a5a4a r0.12"), *[b(.17, .1, .12, .1 * math.cos(a), .48, .1 * math.sin(a), "#6b372a r0.6", r=.04, turn=[0, a * 60, 10]) for a in (0, 1.9, 3.9)], tube([[0, 0, 0], [.02, .3, .02], [.08, .42, .03]], .01, IRON, .12, .5, .06), hit(.5, .82, .5, 0, 0, 0)], script="moby/cabin_look")
PROPS["moby_cabin_molasses"] = prop([*cask(.2, .52), b(.34, .3, .3, 0, 0, 0, "none"), cyl(.03, .08, 0, .1, .2, BEAM_LOOSE, turn=[90, 0, 0]), lathe([[0, 0], [.09, .0], [.075, .003], [0, .004]], .03, 0, .33, "#2a140a r0.05", sides=14), sph(.014, .02, .014, 0, .072, .245, "#2a140a r0.05", sides=8), hit(.36, .52, .36, 0, 0, 0)], script="moby/cabin_look")
PROPS["moby_cabin_pegs"] = prop([b(1.2, .1, .025, 0, 1.7, .012, MAHOGANY, r=.008), *[cyl(.02, .1, x, 1.7, .07, MAHOGANY, turn=[70, 0, 0]) for x in (-.45, -.15, .15, .45)],
    tube([[-.05, 0, 0], [-.08, -.3, .02], [-.07, -.62, .02]], .03, "#7d3a34 r0.95", -.1, 1.74, .08), tube([[.0, 0, .02], [.03, -.3, .04], [.02, -.52, .04]], .03, "#7d3a34 r0.95", -.1, 1.74, .08)],
    models=[model("moby_hats", -.45, 1.745, .015, only=["Cap"], turn=[78, 0, 0]), model("moby_hats", .15, 1.77, .02, only=["Tall"], turn=[74, 0, 0])])

# --- The pantry
PROPS["moby_cabin_crockery"] = prop([b(1.24, .05, .025, 0, 1.94, .012, BEAM_LOOSE), b(1.24, .05, .025, 0, 1.64, .012, BEAM_LOOSE)], script="moby/cabin_crockery")
PROPS["moby_cabin_sink"] = prop([s(1.1, .04, .5, 0, .86, 0, TIMBER_LOOSE, r=.01), b(1.06, .84, .02, 0, 0, .22, WORN), b(1.06, .84, .02, 0, 0, -.22, WORN), b(.02, .84, .44, .52, 0, 0, WORN), b(.02, .84, .44, -.52, 0, 0, WORN), *[b(.46, .6, .015, x, .1, .235, WORN, r=.006) for x in (-.26, .26)], *[cyl(.022, .02, x, .42, .25, GOLD, turn=[90, 0, 0]) for x in (-.06, .06)],
    b(.52, .012, .34, 0, .898, .04, LEAD), *[b(.54, .05, .02, 0, .89, z, LEAD, r=.008) for z in (-.13, .21)], *[b(.02, .05, .34, x, .89, .04, LEAD, r=.008) for x in (-.26, .26)], cyl(.04, .006, .05, .908, .1, EBONY), hit(1.1, .9, .48, 0, 0, 0), b(.12, .03, .08, .42, .9, .12, "#cfc6a8 r0.6", r=.012), lathe([[0, 0], [.03, 0], [.035, .05], [.02, .1], [0, .1]], -.42, .9, .1, "#6d5a46 r0.6", sides=12)], script="moby/cabin_pump")
PROPS["moby_cabin_counter"] = prop([s(1.5, .04, .46, 0, .92, .23, TIMBER_LOOSE, r=.01), b(1.46, .92, .02, 0, 0, .012, WORN), *[b(.025, .92, .42, x, 0, .22, WORN) for x in (-.73, 0, .73)], b(1.46, .1, .42, 0, 0, .22, WORN), b(1.46, .02, .4, 0, .5, .22, WORN), hit(1.5, .94, .46, 0, 0, .23),
    b(.42, .11, .26, -.4, .96, .24, "#6e4a2c r0.7", r=.006), b(.36, .005, .2, -.4, 1.045, .24, "#6e4a2c r0.7"), lathe([[0, 0], [.09, 0], [.1, .02], [.1, .16], [.085, .18], [.09, .2], [.1, .2], [.1, .215], [.02, .225], [.02, .245], [0, .25]], .12, .96, .22, "#a8987a r0.6", sides=18), lathe([[0, 0], [.07, 0], [.08, .02], [.08, .14], [.05, .17], [.05, .2], [0, .2]], .34, .96, .2, "#6d5a46 r0.5", sides=16), b(.24, .025, .17, .6, .96, .24, BEAM_LOOSE, r=.005), b(.022, .003, .22, .6, .987, .23, STEEL, turn=[0, 30, 0]),
    *[lathe([[0, 0], [.11, .003], [.14, .02], [.13, .022], [0, .012]], -.36, .52 + .018 * i, .2, "#c9c2ae r0.3", sides=16) for i in range(6)], *[cyl(.1, .15, .2 + .22 * i, .12, .2, ("#5d6266 r0.7 m0.4", "#6e4a2c r0.7", "#5d6266 r0.7 m0.4")[i]) for i in range(3)], *[b(.2, .14, .2, -.55 + .24 * i, .1, .2, "#8a7a52 r0.95", r=.05) for i in range(3)]], script="moby/cabin_bread")
PROPS["moby_cabin_cupboard_door"] = prop([], script="moby/cabin_opens")
PROPS["moby_cabin_butter_note"] = prop([b(.1, .07, .002, 0, 1.0, .325, PAPER), ], script="moby/cabin_look")


def look(id, kind, x, z, yaw, prompt, lines, size=(.3, .3, .3), at=(0, 1, 0), noise=None, **k):
    return P(id, kind, x, z, yaw, prompt=prompt, lines=lines, size=list(size), at=list(at), **({"noise": noise} if noise else {}), **k)


def doc(id, text, x, y, z, yaw=0, standing=False):
    return P(id, "document", x, z, yaw, y=y, text="moby_cabin/" + text, **({"standing": True} if standing else {}))


def opens(id, kind, x, z, yaw, style, size, at, title, lines=(), y=None, **k):
    return P(id, kind, x, z, yaw, y=y, style=style, size=list(size), at=list(at), title=title, lines=list(lines), **k)


def place():
    walls = [
        wall("cabin_state_south", [-20, 8.0], [-16.4, 8.0], BOARD, thickness=.08, height=HIGH),
        wall("cabin_state_east", [-16.4, 5], [-16.4, 8.04], BOARD, [gap("cabin_state_way", 1.42, .95, 2.05)], thickness=.08, height=HIGH),
        wall("cabin_starbuck_wall", [-16.9, 1.3], [-16.9, 5], BOARD, [gap("cabin_starbuck_way", 3.1, .95, 2.05)], thickness=.08, height=HIGH),
        wall("cabin_mates_wall", [-16.9, 3.85], [-11.7, 3.85], BOARD, [gap("cabin_stubb_way", 2.35, .95, 2.05), gap("cabin_flask_way", 4.55, .75, 2.05)], thickness=.08, height=HIGH),
        wall("cabin_stubb_wall", [-13.9, 1.3], [-13.9, 3.85], BOARD, thickness=.08, height=HIGH), wall("cabin_flask_wall", [-11.7, 1.3], [-11.7, 3.89], BOARD, thickness=.08, height=HIGH),
        wall("cabin_slop_wall", [-8.6, 1.3], [-8.6, 2.2], BOARD, thickness=.08, height=HIGH),
        wall("cabin_pantry_south", [-12.5, 7.9], [-9.86, 7.9], BOARD, thickness=.08, height=HIGH), wall("cabin_pantry_east", [-9.9, 5], [-9.9, 7.9], BOARD, [gap("cabin_pantry_way", 2.15, .95, 2.05)], thickness=.08, height=HIGH),
    ]
    props = [
        # Overhead and around
        P("cabin_beams", "moby_cabin_beams_cabin", -15.0, 11.0), P("cabin_beams_long", "moby_cabin_beams_cabin_long", -15.0, 11.0), P("cabin_beams_stern", "moby_cabin_beams_stern", -19.0, 10.0), P("cabin_beams_mess", "moby_cabin_beams_mess", -9.25, 10.0), P("cabin_beams_rooms", "moby_cabin_beams_rooms", -13.0, 3.15),
        P("cabin_panel_east", "moby_cabin_panel_east", -12.6, 10.0, -90), P("cabin_panel_north", "moby_cabin_panel_north", -14.5, 5.1), P("cabin_panel_state", "moby_cabin_panel_state", -18.1, 8.04), P("cabin_panel_mess_east", "moby_cabin_panel_mess_east", -6.1, 10.0, -90),
        P("cabin_panel_mess_west", "moby_cabin_panel_mess_west", -12.4, 11.4, 90), P("cabin_panel_mess_north", "moby_cabin_panel_mess_north", -7.98, 5.1), P("cabin_panel_pantry", "moby_cabin_panel_pantry", -11.15, 7.94),
        P("cabin_side_cabin", "moby_cabin_side_cabin", -16.2, 14), P("cabin_side_mess", "moby_cabin_side_mess", -9.25, 14), P("cabin_side_rooms", "moby_cabin_side_rooms", -13, 2),
        # The stern
        P("cabin_transom", "moby_cabin_transom", -19.85, 11.48, 90), *[P(f"cabin_window_{i + 1}", "moby_cabin_stern_window", -19.83, 7.0 + 2 * i, 90) for i in range(4)], P("cabin_white", "moby_cabin_white", -19.8, 11.0, -90),
        opens("cabin_transom_locker", "moby_cabin_transom_locker", -19.25, 11.48, 90, "door", (1.1, .26, .02), (-.55, .22, .02), "transom locker", ["Three more rolls of charts, for the other oceans.", "“… a large wrinkled roll of yellowish sea charts …” The rest of the locker holds candle ends."], material=WORN, trim=GOLD, angle=100),
        # Table, log and what hangs over them
        P("cabin_floorcloth", "moby_cabin_floorcloth", -16.0, 11.0), P("cabin_chart_table", "moby_cabin_chart_table", -16.75, 11.0, 90), P("cabin_chair", "moby_cabin_chair", -15.55, 11.0, -90), P("cabin_lamp", "moby_cabin_lamp", -16.95, 11.0), P("cabin_telltale", "moby_cabin_telltale", -15.35, 11.0),
        P("cabin_log", "moby_cabin_log_desk", -17.75, 14.49, 180), P("cabin_quadrant", "moby_cabin_quadrant_shelf", -18.78, 14.85, 180, deck=[-.45, 0, 1.5], window=[.17, 1.42, 1.85], beyond=[12, 1.42, 1.85]), P("cabin_stool", "moby_cabin_stool", -17.45, 13.2, 0),
        look("cabin_old_logs", "moby_cabin_old_logs", -12.645, 9.55, -90, "Take down an old log-book", ["Ship Constant, 1836. “Saw nothing.”", "Bark Obadiah, 1838. “Tried out and stowed down. Rain.” There is a pressed flower between the leaves.", "Ship Amity, 1838. “Spoke the Two Sisters. They had seen the white whale in January.”",
            "Ship Patience, 1839. The last pages are drawings of whales.", "Ship Rosamund, 1840. “All hands well.”"], (1.2, 1.2, .3), (0, 1.25, .2), "page"),
        P("cabin_barometer", "moby_cabin_barometer", -12.6, 11.35, -90), P("cabin_trumpet", "moby_cabin_trumpet", -12.6, 13.3, -90), P("cabin_legs", "moby_cabin_legs", -12.6, 14.1, -90),
        opens("cabin_chest", "moby_cabin_chest", -14.3, 14.5, 180, "lid", (.97, .035, .48), (0, .45, -.24), "captain's sea chest", ["A good coat, a child's sock, and a lock of hair in a paper.", "Under the coat is a small whale carved from bone. There is white paint left in the cuts."]),
        P("cabin_bucket", "moby_cabin_bucket", -18.9, 8.4), P("cabin_muskets", "moby_cabin_muskets", -15.98, 5.1),
        doc("cabin_orders", "orders", -16.95, 1.5, 14.86, 180, True), doc("cabin_old_log", "old_log", -16.35, .785, 10.12, 80),
        # Ahab's stateroom
        P("cabin_state_door", "moby_cabin_blind_door", -16.4, 6.42, 90, width=.95), P("cabin_cot", "moby_cabin_cot", -18.35, 5.52, top=.92, size=[1.8, .66], head=-1.0, swings=True, settling="“… the pillow a sort of frightful hot, as though a baked brick had been on it”", dreams=["You dream of a chart of the Pacific, with a line ruled along the equator.", "You dream that you are walking on a beach at Nantucket.", "“Stern all! Oh Moby Dick, I clutch thy heart at last!”"]),
        look("cabin_washstand", "moby_cabin_washstand", -18.95, 7.96, 180, "Look at the washstand", ["The razor case is empty.", "The looking-glass is turned to the wall."], (.6, .9, .4), (0, 1.15, .2), "moby_cabin_plate"),
        P("cabin_state_lamp", "moby_cabin_wall_lamp", -17.6, 7.96, 180, flame=[0, 1.785, .13]),
        # The passage and the slop closet
        P("cabin_medicine", "moby_cabin_medicine_chest", -7.6, 1.66), doc("cabin_medicine_book", "medicine_book", -6.85, .905, 1.72, 8), P("cabin_medicine_stand", "moby_cabin_medicine_stand", -6.85, 1.7), P("cabin_slop_shelf", "moby_cabin_slop_shelf", -7.3, 1.4),
        look("cabin_oilskins", "moby_cabin_oilskins", -7.35, 4.9, 180, "Go through the pockets", ["A pipe stem, a length of marline, and some sand.", "Half a biscuit.", "A note: “Mr. Stubb, middle watch.”"], (1.4, 1.0, .3), (0, 1.25, .12), "moby_cabin_cloth"),
        P("cabin_passage_lamp", "moby_cabin_wall_lamp", -11.2 - .54, 2.6, 90, flame=[0, 1.785, .13]), P("cabin_passage_lamp_west", "moby_cabin_wall_lamp", -13.3, 3.89, 0, flame=[0, 1.785, .13]),
        # Starbuck
        P("cabin_starbuck_door", "moby_cabin_blind_door", -16.9, 4.4, 90, width=.95), P("cabin_starbuck_bunk", "moby_cabin_bunk_starbuck", -18.88, 1.81, 0, top=.62, size=[1.9, .78], settling="The blanket is squared at the corners.", dreams=["You dream of a hill at Nantucket, and a boy looking for a sail.", "You dream of putting a musket back in its rack."]),
        look("cabin_starbuck_desk", "moby_cabin_desk", -19.85, 3.45, 90, "Look along the books", ["Navigation, sermons, and a book on keeping bees.", "A book on farming, with notes in the margins."], (.5, .25, .16), (-.2, 1.05, .07), "page", flame=[-.36, .912, .16]), P("cabin_starbuck_chair", "moby_cabin_side_chair", -19.0, 3.5, -90),
        doc("cabin_letter", "letter_mary", -19.5, .757, 3.42, 84), doc("cabin_bible", "bible", -18.1, .67 + .035, 1.72, 160), look("cabin_drawing", "moby_cabin_boys_drawing", -19.85, 4.35, 90, "Look at the drawing", ["A hill, a person on it, and a ship. On the back: “For Father.”"], (.26, .22, .06), (0, 1.45, .03)),
        opens("cabin_starbuck_chest", "moby_cabin_chest", -17.5, 2.2, -90, "lid", (.97, .035, .48), (0, .45, -.24), "sea chest", ["Folded flannel shirts and a carpenter's level.", "Under the shirts there is a spare lamp, wrapped in oilcloth."]),
        P("cabin_starbuck_lamp", "moby_cabin_wall_lamp", -18.2, 4.9, 180, flame=[0, 1.785, .13]),
        # Stubb
        P("cabin_stubb_door", "moby_cabin_blind_door", -14.55, 3.85, 180, width=.95, one_way=True), P("cabin_stubb_bunk", "moby_cabin_bunk_stubb", -15.87, 1.81, 0, top=.62, size=[1.9, .78], settling="The blanket smells of pipe smoke.", pyramid=True, spoken=["dream_1", "dream_2", "dream_3"]),
        P("cabin_stubb_rack", "moby_cabin_stubbs_rack", -15.9, 1.4), look("cabin_nightcap", "moby_cabin_nightcap", -16.86, 3.15, 90, "Look at the nightcap", ["A nightcap from Aunt Charity, his sister-in-law.", "The label says: “For Stubb.” There are small burns in the wool."], (.22, .36, .2), (0, 1.56, .1), "moby_cabin_cloth"),
        P("cabin_stubb_locker", "moby_cabin_locker", -14.5, 1.4), opens("cabin_stubb_locker_door", "moby_cabin_cupboard_door", -14.5, 1.4, 0, "door", (.53, .68, .02), (-.265, .47, .4), "locker", ["Tobacco, a fiddle string, and a bottle marked “Snuff.”", "There is more tobacco at the back."], material=WORN, trim=GOLD, louvers=True, opening="cupboard_open", closing="cupboard_close"),
        P("cabin_stubb_lamp", "moby_cabin_wall_lamp", -13.94, 2.4, -90, flame=[0, 1.785, .13]),
        # Flask
        P("cabin_flask_curtain", "moby_cabin_curtain", -12.35, 3.85, 0, width=.75), P("cabin_flask_bunk", "moby_cabin_bunk_flask", -13.03, 1.78, 0, top=.62, size=[1.62, .72], settling="There are biscuit crumbs in the blanket.", dreams=["You dream of dinner, and wake before it is served.", "You dream of bread and butter."]),
        P("cabin_flask_drawers", "moby_cabin_flasks_drawers", -13.86, 3.2, 90), opens("cabin_flask_drawer", "moby_cabin_cupboard_door", -13.86, 3.2, 90, "drawer", (.58, .2, .3), (0, .66, .4), "drawer", ["An empty butter dish.", "A shinbone, wrapped in a clean handkerchief.", "Forty-one biscuits."], material=WORN, trim=GOLD, opening="moby_cabin_latch", closing="moby_cabin_latch"),
        P("cabin_flask_shoes", "moby_cabin_shoes", -12.75, 2.45, 20), doc("cabin_flask_account", "flask_dinners", -13.7, .825, 3.42, 95),
        # The mess
        P("cabin_mast", "moby_cabin_mizzenmast", -11.2, 9.4), P("cabin_bell", "moby_cabin_bell", -11.2, 9.62), P("cabin_mess_table", "moby_cabin_mess_table", -8.6, 9.9), P("cabin_skylight", "moby_cabin_skylight", -8.45, 9.9),
        look("cabin_sideboard", "moby_cabin_sideboard", -8.2, 14.85, 180, "Straighten the pewter", ["The plates are stamped with the ship's name.", "Eleven plates. One hook is empty."], (1.4, .7, .2), (0, 1.55, .1), "moby_cabin_pewter"),
        look("cabin_beef", "moby_cabin_beef_cask", -10.4, 14.35, 180, "Stir the beef", ["Salt beef, in brine.", "The larger joints are at the bottom.", "The mark on the cask says it was packed eleven months ago."], (.5, .3, .5), (0, .75, 0), "moby_cabin_splash"),
        look("cabin_molasses", "moby_cabin_molasses", -11.05, 14.45, 180, "Look at the molasses", ["The cask leaks a little at the tap, as Captain Bildad thought."], (.4, .5, .4), (0, .28, .05), "moby_cabin_drops"),
        P("cabin_pegs", "moby_cabin_pegs", -11.9, 14.85, 180), P("cabin_mess_lamp_east", "moby_cabin_wall_lamp", -6.1, 9.0, -90, flame=[0, 1.785, .13]), P("cabin_mess_lamp_south", "moby_cabin_wall_lamp", -6.75, 14.85, 180, flame=[0, 1.785, .13]), P("cabin_mess_lamp_west", "moby_cabin_wall_lamp", -11.5, 7.94, 0, flame=[0, 1.785, .13]),
        P("cabin_mess_chest", "moby_cabin_mess_seat", -6.45, 6.35, -90), P("cabin_slung", "moby_cabin_slung", -9.2, 12.9, 0, y=2.38), P("cabin_stores_hung", "moby_cabin_stores_hung", -10.75, 14.35, 0, y=2.56),
        look("cabin_harness", "moby_cabin_harness_cask", -6.62, 7.75, -90, "Look at the harness cask", ["The day's beef soaks in here to take out the salt.", "The lid has a hasp, and the steward has the key."], (.6, .4, .6), (0, .75, 0), "moby_cabin_splash"),
        look("cabin_mess_oilskins", "moby_cabin_mess_oilskins", -7.3, 5.1, 0, "Go through the pockets", ["A clasp knife and a heel of tobacco.", "Two walnuts."], (1.3, 1.0, .3), (0, 1.25, .15), "moby_cabin_cloth"),
        P("cabin_mess_lantern_south", "moby_hold_lamp", -9.45, 12.4, 0, y=2.51, drop=.5, luck=.4), P("cabin_mess_lantern_north", "moby_hold_lamp", -7.5, 6.6, 20, y=2.51, drop=.5, luck=.8), P("cabin_lobby_lantern", "moby_hold_lamp", -10.8, 3.1, -14, y=2.55, drop=.5, luck=1.3),
        opens("cabin_mess_steward_chest", "moby_cabin_chest_red", -12.13, 13.62, 90, "lid", (.82, .035, .44), (0, .41, -.22), "steward's chest", ["Aprons, a spare ladle, and a sermon he has copied out.", "A paper of gingerbread, half gone."]),
        # The pantry
        P("cabin_pantry_door", "moby_cabin_blind_door", -9.9, 7.15, 90, width=.95), P("cabin_crockery", "moby_cabin_crockery", -11.2, 5.1, 0), P("cabin_crockery_west", "moby_cabin_crockery", -12.4, 6.75, 90), P("cabin_sink", "moby_cabin_sink", -12.12, 6.75, 90), P("cabin_counter", "moby_cabin_counter", -11.0, 5.1, 0),
        opens("cabin_counter_left", "moby_cabin_cupboard_door", -11.0, 5.1, 0, "door", (.7, .78, .02), (-.715, .5, .445), "cupboard", ["Plates, and some broken ones, with a pot of glue.", "Three sacks of flour."], material=WORN, trim=GOLD, louvers=True, opening="cupboard_open", closing="cupboard_close"),
        opens("cabin_counter_right", "moby_cabin_cupboard_door", -11.0, 5.1, 0, "door", (.7, .78, .02), (.715, .5, .445), "cupboard", ["Tins of coffee, tea and mustard."], material=WORN, trim=GOLD, louvers=True, right=True, opening="cupboard_open", closing="cupboard_close"),
        P("cabin_breakages", "document", -9.945, 6.0, -90, y=1.5, text="moby_cabin/breakages", standing=True), P("cabin_pantry_lamp", "moby_cabin_wall_lamp", -12.0, 7.86, 180, flame=[0, 1.785, .13]),
    ]
    g = lambda id, x, z, y, e, r, c=OIL: Lt(id, x, z, y, (.2, .2), e, r, c, panel=False)
    lights = [
        g("cabin_glow_log", -17.4, 14.1, 1.9, .75, 4), g("cabin_glow_east", -13.4, 10.2, 2.1, .7, 5), g("cabin_glow_door", -14.4, 6.3, 2.1, .6, 4), g("cabin_glow_state", -17.7, 6.7, 2.0, .7, 3.4),
        *[g(f"cabin_dusk_{i + 1}", -19.3, 7.0 + 2 * i, 1.6, .5, 3.4, DUSK) for i in range(4)],
        g("cabin_glow_mess", -8.6, 9.0, 2.3, 1.0, 5.5), g("cabin_glow_mess_south", -8.6, 13.6, 2.0, .7, 4.5), g("cabin_sky", -8.45, 10.4, 2.5, .6, 4, DUSK), g("cabin_glow_mast", -11.3, 8.6, 1.95, .5, 3.6), g("cabin_glow_pantry", -11.4, 7.1, 2.0, .8, 3.4),
        g("cabin_glow_lobby", -10.2, 2.9, 2.0, .8, 4.5), g("cabin_glow_slop", -7.3, 2.6, 2.1, .7, 3.6), g("cabin_glow_passage", -13.6, 4.4, 2.0, .6, 3.6), g("cabin_glow_starbuck", -18.4, 3.6, 1.9, .9, 4), g("cabin_glow_stubb", -14.6, 2.6, 1.9, .8, 3.4), g("cabin_glow_flask", -12.6, 2.8, 1.9, .55, 3),
    ]
    lights += [g("cabin_glow_mess_north", -7.5, 6.6, 2.0, .8, 4.5)]
    lights = [{**l, "energy": rn(l["energy"] * 1.35)} for l in lights] # Dark boards give little back
    return {"walls": on(BELOW, *walls), "props": on(BELOW, *props), "lights": on(BELOW, *lights)}


PROPS["moby_cabin_medicine_stand"] = prop([s(.5, .035, .42, 0, .865, 0, BEAM_LOOSE, r=.008), b(.46, .86, .38, 0, 0, 0, WORN, r=.006), b(.36, .62, .015, 0, .12, .192, WORN, r=.006), hit(.5, .88, .4, 0, 0, 0), lathe([[0, 0], [.03, 0], [.032, .01], [.028, .07], [.026, .07], [.027, .014], [0, .01]], .17, .9, -.1, "#a7b0a8 r0.1 a0.45", sides=12)])
PROPS["moby_cabin_mess_seat"] = prop([s(1.2, .4, .42, 0, 0, .0, WORN, r=.008), b(1.24, .04, .46, 0, .4, 0, MAHOGANY, r=.01), b(1.16, .07, .4, 0, .44, 0, CUSHION, r=.03), *[b(.5, .24, .015, x, .09, .215, WORN, r=.006) for x in (-.29, .29)]], seats=[{"at": [x, .5, .02], "size": [.58, .9, .46]} for x in (-.29, .29)])

VIEWS = [
    {"name": "stern", "level": 54, "at": [-13.2, 1.67, 13.4], "yaw": 74, "pitch": -6}, {"name": "table", "level": 54, "at": [-14.2, 1.67, 9.2], "yaw": 128, "pitch": -18}, {"name": "cabin_east", "level": 54, "at": [-18.6, 1.67, 9.2], "yaw": -105, "pitch": -4},
    {"name": "cabin_south", "level": 54, "at": [-16.6, 1.67, 9.0], "yaw": 183, "pitch": -8}, {"name": "chart", "level": 54, "at": [-15.4, 1.67, 11.0], "yaw": 90, "pitch": -40, "station": "Generated/Props/CabinChartTable/Station", "use": True}, {"name": "log", "level": 54, "at": [-17.75, 1.67, 13.6], "yaw": 180, "pitch": -40, "station": "Generated/Props/CabinLog/Station", "use": True},
    {"name": "quadrant", "level": 54, "at": [-18.3, 1.67, 13.2], "yaw": 200, "pitch": -28}, {"name": "muskets", "level": 54, "at": [-14.6, 1.67, 7.4], "yaw": 30, "pitch": -8}, {"name": "stateroom", "level": 54, "at": [-16.75, 1.67, 7.0], "yaw": 84, "pitch": -14}, {"name": "overhead", "level": 54, "at": [-14.7, 1.3, 11.3], "yaw": 80, "pitch": 32},
    {"name": "mess", "level": 54, "at": [-7.0, 1.67, 13.4], "yaw": 28, "pitch": -12}, {"name": "mess_table", "level": 54, "at": [-8.6, 1.35, 11.6], "yaw": 0, "pitch": -22}, {"name": "mess_south", "level": 54, "at": [-10.2, 1.67, 11.0], "yaw": 190, "pitch": -10}, {"name": "pantry", "level": 54, "at": [-10.2, 1.67, 7.3], "yaw": 50, "pitch": -12},
    {"name": "lobby", "level": 54, "at": [-11.2, 1.67, 4.3], "yaw": -60, "pitch": -6}, {"name": "medicine", "level": 54, "at": [-7.2, 1.67, 3.0], "yaw": 5, "pitch": -22}, {"name": "starbuck", "level": 54, "at": [-17.2, 1.67, 4.4], "yaw": 55, "pitch": -12},
    {"name": "stubb", "level": 54, "at": [-14.3, 1.67, 3.5], "yaw": 45, "pitch": -10}, {"name": "flask", "level": 54, "at": [-12.1, 1.67, 3.6], "yaw": 40, "pitch": -20},
]
