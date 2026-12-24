"""Room 1 on the upstairs corridor: the clocks, stopped at the family's hours."""
from floor_kit import *
from haunted.corridor import WOOD, BRASS, GREEN, UP, GAS, legs, book, round_table

DARK, BLACK, GOLD = "haunted_wood", "#141216 r0.25", "hotel_gold"
FACE = "#2a2018 r0.6"


def ring(r, deep, mat=WOOD, lip=.03, z=0.0, y=0.0):
    """A turned ring round a dial, facing +Z, its back on the wall."""
    o = lathe([[0, 0], [r + lip, 0], [r + lip, deep * .5], [r + lip * .7, deep * .8], [r + lip * .3, deep], [r, deep], [r - .004, deep * .62], [0, deep * .62]], 0, y - deep / 2, z + deep / 2, mat, sides=32, turn=[90, 0, 0])
    return o


def bezel(r, z, y=0.0): return lathe([[r - .004, 0], [r + .008, 0], [r + .008, .006], [r, .009], [r - .004, .006]], 0, y - .0045, z + .0045, BRASS, sides=32, turn=[90, 0, 0])


# Each look's dial is at the origin, and the numbers in LOOKS in clock.gd match these.
def school(): return [ring(.16, .07, lip=.05), bezel(.16, .062)]


def drop():
    oct_ = [[math.cos(math.radians(22.5 + 45 * i)) * .215, math.sin(math.radians(22.5 + 45 * i)) * .215 + .2] for i in range(8)]
    case = [[-.11, 0], [0, -.1], [.11, 0], [.13, .22], [-.13, .22]]
    return [prism(oct_, .075, 0, -.2, .0375, WOOD), ring(.15, .1, lip=.022), bezel(.15, .09), prism([[x, y + .1] for x, y in case], .065, 0, -.46, .0325, WOOD), cyl(.13, .004, 0, -.305, .068, BLACK, turn=[90, 0, 0]),
        lathe([[.062, 0], [.074, 0], [.07, .01], [.062, .008]], 0, -.309, .07, BRASS, sides=24, turn=[90, 0, 0])]


def vienna():
    p = [b(.36, 1.02, .03, 0, -.72, .015, WOOD), b(.3, .9, .004, 0, -.66, .032, BLACK), b(.36, .05, .16, 0, .27, .08, WOOD, r=.008), b(.36, .05, .16, 0, -.74, .08, WOOD, r=.008)]
    for x in (-.155, .155): p += [lathe([[0, 0], [.02, 0], [.022, .03], [.012, .06], [.018, .12], [.014, .3], [.018, .5], [.013, .7], [.021, .86], [.022, .9], [.014, .93], [0, .93]], x, -.69, .13, WOOD, sides=12), lathe([[0, 0], [.018, 0], [.024, .03], [.01, .06], [0, .09]][::1], x, .32, .13, WOOD, sides=12), lathe([[0, 0], [.008, .02], [.022, .06], [.018, .08], [0, .08]], x, -.82, .13, WOOD, sides=12)]
    p += [prism([[-.2, 0], [.2, 0], [.16, .05], [.1, .07], [.07, .14], [0, .19], [-.07, .14], [-.1, .07], [-.16, .05]], .05, 0, .32, .12, WOOD), lathe([[0, 0], [.02, .01], [.028, .04], [.012, .07], [.016, .09], [0, .12]], 0, .5, .12, WOOD, sides=12)]
    p += [ring(.12, .02, BLACK, .008, z=.034), bezel(.12, .045), lathe([[0, 0], [.02, .01], [.02, .13], [0, .14]], -.06, -.42, .07, BRASS, sides=14), lathe([[0, 0], [.02, .01], [.02, .13], [0, .14]], .06, -.5, .07, BRASS, sides=14), tube([[-.06, .14, .07], [-.06, .28, .07]], .0015, BRASS, y=-.42), tube([[.06, .14, .07], [.06, .36, .07]], .0015, BRASS, y=-.5)]
    return p


def cuckoo():
    house = [[-.13, 0], [.13, 0], [.13, .2], [.2, .17], [0, .36], [-.2, .17], [-.13, .2]]
    p = [prism(house, .11, 0, -.12, .055, WOOD), b(.26, .02, .16, 0, .145, .08, WOOD, r=.004)]
    p += [b(.27, .018, .15, side * .095, .145, .07, "#2c1c12 r0.7", turn=[0, 0, -side * 43]) for side in (-1, 1)]
    for a in range(-70, 251, 20):
        r = math.radians(a)
        p.append(sph(.05, .028, .02, math.cos(r) * .115, math.sin(r) * .115 - .014, .115, "#3c2414 r0.7" if a % 40 else "#4a3020 r0.7", sides=8))
    p += [ring(.075, .02, FACE, .006, z=.108), bezel(.075, .12), b(.07, .075, .012, 0, .115, .118, "#2c1c12 r0.7", r=.003), b(.004, .006, .006, .025, .15, .126, BRASS)]
    for x, l in ((-.05, .5), (.05, .72)): p += [tube([[x, 0, .06], [x, l - .1, .06]], .002, BRASS, y=-.12 - l + .1), lathe([[0, 0], [.012, .015], [.022, .05], [.016, .1], [.006, .13], [0, .13]], x, -.12 - l - .03, .06, "#3a2a1c r0.6", sides=10)]
    return p


def banjo():
    return [ring(.13, .07, WOOD, .02), bezel(.13, .065), prism([[-.045, .0], [.045, 0], [.075, .34], [-.075, .34]][::-1], .05, 0, -.46, .025, WOOD), b(.09, .3, .004, 0, -.44, .051, "#5a1822 r0.3"), b(.27, .2, .07, 0, -.66, .035, WOOD, r=.01), b(.2, .13, .004, 0, -.625, .072, BLACK), b(.2, .006, .006, 0, -.63, .072, BRASS), b(.2, .006, .006, 0, -.495, .072, BRASS),
        lathe([[0, 0], [.03, 0], [.02, .02], [.035, .05], [.02, .08], [0, .12]], 0, .15, .035, GOLD, sides=14), tube([[-.09, -.12, .03], [-.12, -.22, .03], [-.09, -.32, .03], [-.13, -.46, .03]], .008, GOLD), tube([[.09, -.12, .03], [.12, -.22, .03], [.09, -.32, .03], [.13, -.46, .03]], .008, GOLD)]


def tambour():
    """A black marble mantel clock. Its dial is 0.15 above its foot."""
    p = [b(.42, .03, .15, 0, -.15, .0, BLACK, r=.006), b(.38, .05, .13, 0, -.12, 0, "marble_green"), b(.36, .02, .12, 0, -.07, 0, BLACK, r=.004), b(.2, .2, .11, 0, -.05, 0, BLACK), cyl(.27, .11, 0, -.055, 0, BLACK, turn=[90, 0, 0])]
    for x in (-.14, .14): p += [lathe([[0, 0], [.022, 0], [.018, .012], [.014, .02], [.012, .14], [.018, .15], [.022, .16], [0, .16]], x, -.05, .02, GOLD, sides=14), lathe([[0, 0], [.018, .01], [.02, .03], [.008, .05], [0, .07]], x, .11, .02, GOLD, sides=12)]
    p += [b(.07, .012, .09, x, .1, .0, BLACK) for x in (-.14, .14)] + [bezel(.085, .055)]
    return p


def carriage():
    """A brass traveling clock, its dial 0.11 above its foot."""
    p = [b(.12, .02, .1, 0, -.11, 0, GOLD, r=.005), b(.12, .02, .1, 0, .07, 0, GOLD, r=.005), b(.09, .16, .07, 0, -.09, 0, BLACK), tube([[-.045, 0, 0], [-.045, .035, 0], [0, .05, 0], [.045, .035, 0], [.045, 0, 0]], .005, GOLD, y=.09), bezel(.042, .036)]
    return p + [lathe([[0, 0], [.007, 0], [.005, .02], [.007, .08], [.005, .14], [.008, .16], [0, .16]], x, -.09, z, GOLD, sides=10) for x in (-.05, .05) for z in (-.04, .04)]


def shelf(w):
    return [b(w, .03, .24, 0, -.03, .12, WOOD, r=.006), b(w, .05, .02, 0, -.08, .01, WOOD)] + [prism([[0, .16], [.2, .16], [.19, .12], [.1, .1], [.04, .02], [0, 0]], .025, x, -.19, .0, WOOD, turn=[0, -90, 0]) for x in (-w / 2 + .08, w / 2 - .08)]


def bench():
    """The clockmaker's bench. The house clock stands on it with its back off."""
    p = [b(1.5, .05, .68, 0, .79, 0, "#5a3c22 r0.55", r=.006), b(1.4, .12, .58, 0, .67, 0, WOOD), hit(1.5, .84, .68, 0, 0, 0)] + legs(1.32, .52, .67, .035)
    p += [b(1.5, .05, .02, 0, .84, -.33, WOOD)]
    # The movement: two brass plates, pillars, wheels and a big dial.
    p += [b(.34, .4, .008, -.25, .9, z, GOLD, r=.003) for z in (-.16, -.08)] + [cyl(.012, .08, -.25 + x, .9 + y, -.12, BRASS, turn=[90, 0, 0]) for x in (-.14, .14) for y in (.03, .34)]
    for x, y, r, z in ((-.05, .1, .09, -.1), (.07, .18, .06, -.12), (-.03, .27, .05, -.14), (.08, .06, .035, -.1)):
        p += [lathe([[r * .2, 0], [r, 0], [r, .004], [r * .2, .004]], -.25 + x, .9 + y - .002, z, GOLD, turn=[90, 0, 0], sides=28), cyl(.01, .06, -.25 + x, .9 + y - .03, z, "steel", turn=[90, 0, 0])]
    p += [b(.4, .06, .16, -.25, .84, -.11, WOOD, r=.008), ring(.17, .016, "hotel_gold", .012, z=-.075, y=1.13) | {"at": [-.25, rn(1.13 - .008), rn(-.075 + .008)]}, bezel(.17, -.06) | {"at": [-.25, rn(1.13 - .0045), rn(-.06 + .0045)]}]
    # Tools, screws and a loupe.
    p += [lathe([[.07, 0], [.078, 0], [.08, .012], [.074, .012]], .22, .84, .16, BRASS, sides=24)] + [cyl(.012, .006, .2 + .04 * math.sin(k * 2.3), .841, .16 + .04 * math.cos(k * 3.1), GOLD if k % 2 else "steel") for k in range(8)]
    p += [tube([[.38, .848, .02 + k * .05], [.52, .848, .05 + k * .05]], .004, "steel") for k in range(3)] + [tube([[.44, .85, .034 + k * .05], [.53, .85, .053 + k * .05]], .008, "#7a2f1e r0.4") for k in range(3)]
    p += [lathe([[.016, 0], [.02, 0], [.026, .035], [.022, .035]], -.62, .84, .1, "#141216 r0.4", sides=16), b(.3, .004, .22, -.1, .841, .18, "haunted_velvet_green", turn=[0, 4, 0])]
    p += book(.55, .84, -.18, 8, "book_green") + [cyl(.17, .02, .3, .84, -.16, WOOD), cyl(.155, .004, .3, .86, -.16, "haunted_velvet_plum")]
    return p


def stool(): return legs(.24, .24, .55, .02) + [lathe([[0, 0], [.17, 0], [.18, .015], [.17, .035], [0, .04]], 0, .54, 0, WOOD), lathe([[0, 0], [.15, 0], [.155, .02], [.13, .04], [0, .05]], 0, .575, 0, "aq_leather"), hit(.32, .6, .32, 0, 0, 0)]


def watches():
    """A glass-topped table of pocket watches."""
    p = [b(1.1, .14, .56, 0, .66, 0, WOOD, r=.01), b(1.0, .01, .46, 0, .795, 0, "haunted_velvet_plum"), hit(1.1, .86, .56, 0, 0, 0)] + legs(1.0, .46, .66, .024)
    p += [b(1.1, .06, .04, 0, .8, z, WOOD, r=.006) for z in (-.26, .26)] + [b(.04, .06, .5, x, .8, 0, WOOD, r=.006) for x in (-.53, .53)] + [b(1.04, .005, .5, 0, .845, 0, "#c8dce0 r0.05 a0.14")]
    for i in range(12):
        x, z = -.4 + (i % 6) * .16, -.1 + (i // 6) * .2
        p += [lathe([[0, 0], [.03, 0], [.034, .006], [.03, .012], [0, .012]], x, .805, z, GOLD if i % 3 else "haunted_silver", sides=18), cyl(.05, .001, x, .8175, z, "#efe6cf r0.4"), tube([[x, .812, z - .034], [x, .812, z - .05]], .004, GOLD), b(.002, .001, .02, x + .004, .8187, z - .006, BLACK, turn=[0, i * 47, 0]), b(.002, .001, .014, x, .8189, z, BLACK, turn=[0, i * 71, 0])]
        p.append(tube([[x, .81, z - .05], [x + .03, .81, z - .07], [x + .015, .81, z - .09], [x + .05, .81, z - .1]], .0022, GOLD if i % 3 else "haunted_silver", sides=5))
    return p


def lectern():
    return [lathe([[0, 0], [.2, 0], [.21, .02], [.14, .05], [.045, .09], [.03, .2], [.045, .5], [.03, .85], [.06, .95], [0, .95]], 0, 0, 0, WOOD), b(.5, .025, .38, 0, 1.02, 0, WOOD, r=.006, turn=[22, 0, 0]), b(.5, .03, .02, 0, .955, .185, WOOD, r=.005), hit(.4, 1.0, .36, 0, 0, 0)]


def rug(w, d, a, c): return [b(w, .008, d, 0, .001, 0, a), b(w - .16, .003, d - .16, 0, .008, 0, c), b(w - .24, .002, d - .24, 0, .0105, 0, a)]


PROPS = {
    **{f"haunted_corridor_clocks_{n}": prop(p(), script="haunted/corridor/clock", merge=True) for n, p in dict(school=school, drop=drop, vienna=vienna, cuckoo=cuckoo, banjo=banjo, tambour=tambour, carriage=carriage).items()},
    "haunted_corridor_clocks_long": prop([hit(.6, 2.1, .4, 0, 0, 0)], script="haunted/corridor/clock", models=[model("vintage_grandfather_clock_01", y=.12)], merge=False),
    "haunted_corridor_clocks_bench": prop(bench(), script="haunted/corridor/clock_room", merge=True),
    "haunted_corridor_clocks_shelf": prop(shelf(1.3), merge=True), "haunted_corridor_clocks_shelf_short": prop(shelf(.7), merge=True),
    "haunted_corridor_clocks_stool": prop(stool(), merge=True, seats=[{"at": [0, .62, 0], "size": [.4, .8, .4]}]),
    "haunted_corridor_clocks_watches": prop(watches(), merge=True),
    "haunted_corridor_clocks_lectern": prop(lectern(), merge=True),
    "haunted_corridor_clocks_rug": prop(rug(3.4, 2.4, "haunted_velvet_plum", "#8a6a3a r0.95"), merge=True),
    "haunted_corridor_clocks_armchair": prop([hit(.62, .45, .6, 0, 0, 0), hit(.62, .6, .1, 0, .45, -.27)], models=[model("GreenChair_01")], seats=[{"at": [0, .47, .02], "size": [.68, 1.05, .7]}]),
}

W, N, E, S = -19.845, -14.845, -10.08, -7.58
AT = {"w": lambda a: (W, a, 90), "e": lambda a: (E, a, -90), "n": lambda a: (a, N, 0), "s": lambda a: (a, S, 180)}
FACES = dict(school=3, drop=0, vienna=1, cuckoo=5, banjo=0, tambour=2, carriage=3, long=4)
# The family's: whose, look, wall, along it, height of the dial.
FAMILY = [("josiah", "long", "e", -11.2, 0), ("adelaide", "vienna", "e", -9.4, 1.85), ("ambrose", "drop", "e", -13.0, 1.8), ("tansy", "school", "w", -9.0, 1.8), ("pip", "cuckoo", "w", -11.2, 1.9), ("odile", "banjo", "w", -13.3, 1.95), ("finch", "tambour", "s", -12.2, 1.47)]
OTHERS = [("school", "e", -12.1, 2.35), ("vienna", "e", -13.9, 1.95), ("cuckoo", "e", -12.2, 1.5), ("drop", "e", -10.2, 2.2), ("banjo", "e", -8.4, 1.9), ("school", "e", -10.15, 1.45),
    ("drop", "w", -8.2, 1.7), ("vienna", "w", -10.1, 1.9), ("school", "w", -12.2, 2.4), ("drop", "w", -12.2, 1.65), ("cuckoo", "w", -14.2, 1.8), ("school", "w", -9.6, 2.45),
    ("vienna", "n", -15.0, 1.95), ("school", "n", -15.75, 2.1), ("banjo", "n", -14.3, 2.0), ("drop", "n", -19.0, 1.9), ("cuckoo", "n", -11.0, 1.9), ("school", "n", -15.6, 1.5),
    ("drop", "s", -17.0, 1.9), ("school", "s", -18.0, 2.2), ("banjo", "s", -18.9, 1.9), ("vienna", "s", -13.6, 1.95), ("school", "s", -11.0, 2.35), ("carriage", "s", -12.65, 1.43), ("carriage", "s", -11.7, 1.43), ("cuckoo", "s", -17.9, 1.5)]


def clock(id, look, wall_, along, y, owner="", at=""):
    x, z, yaw = AT[wall_](along)
    if look in ("tambour", "carriage"): z -= .12
    if look == "long": x -= .24
    return P("corridor_clocks_" + id, "haunted_corridor_clocks_" + look, x, z, yaw, y=y, look=look, face=FACES[look], **({"whose": owner} if owner else {}), **({"stopped": at} if at else {}))


HOURS = {h["id"]: h["time"] for h in json.loads((R / "data/haunted_corridor.json").read_text())["hours"]}
PLACED = on(UP,
    *[clock(o, look, w, a, y, o, HOURS[o]) for o, look, w, a, y in FAMILY],
    *[clock(f"{look}_{i}", look, w, a, y, at=f"{(i * 5) % 12 + 1}:{(i * 17 + 9) % 60:02d}") for i, (look, w, a, y) in enumerate(OTHERS)],
    P("corridor_clocks_bench", "haunted_corridor_clocks_bench", -14.4, -11.2, 180), P("corridor_clocks_stool", "haunted_corridor_clocks_stool", -13.4, -10.25),
    P("corridor_clocks_rug", "haunted_corridor_clocks_rug", -14.4, -10.6),
    P("corridor_clocks_shelf", "haunted_corridor_clocks_shelf", -12.2, S, 180, y=1.32),
    P("corridor_clocks_watches", "haunted_corridor_clocks_watches", -18.4, -14.2), P("corridor_clocks_lectern", "haunted_corridor_clocks_lectern", -17.3, -9.0, 60),
    P("corridor_clocks_ledger", "document", -17.27, -8.98, 60, y=1.055, text="haunted_corridor/hours", standing=False),
    P("corridor_clocks_armchair", "haunted_corridor_clocks_armchair", -18.4, -11.6, 90), P("corridor_clocks_side", "haunted_corridor_table", -18.7, -10.85, 40), P("corridor_clocks_candle", "haunted_house_candle", -18.62, -10.95, y=.72),
    P("corridor_clocks_bracket_a", "haunted_house_bracket", -16.2, S, 180, y=1.75, shines=True, energy=.9), P("corridor_clocks_bracket_b", "haunted_house_bracket", W, -10.7, 90, y=1.6), P("corridor_clocks_bracket_c", "haunted_house_bracket", -11.6, N, 0, y=1.75, shines=True, energy=.8),
    P("corridor_clocks_drapes_a", "hotel_curtains", -17, N, width=1.8, height=2.75, material="haunted_velvet_plum"), P("corridor_clocks_drapes_b", "hotel_curtains", -13, N, width=1.8, height=2.75, material="haunted_velvet_plum"))
LIGHTS = on(UP, Lt("corridor_clocks_light_a", -16.2, -8.1, 1.95, e=.55, r=7, c=GAS, panel=False), Lt("corridor_clocks_light_b", -19.3, -10.7, 1.9, e=.45, r=6, c=GAS, panel=False), Lt("corridor_clocks_light_c", -11.6, -14.3, 1.95, e=.55, r=7, c=GAS, panel=False))
VIEWS = [{"name": "haunted_corridor_clocks", "level": 67, "at": [-18.6, 1.6, -8.4], "yaw": -120, "pitch": -4}]
