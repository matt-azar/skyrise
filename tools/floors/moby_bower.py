"""The bower in the Arsacides, the still pool at the heart of the Grand Armada, and the
whiteness of the whale: three rooms on level 53. See moby_dick.py and docs/moby_dick.md.

The meshes come from tools/assets/moby_bower_models.py, and scripts put them up. Here are the
solid parts, the ground, the furniture and the places of everything.
"""
from moby_kit import *

THING = "moby/bower_white_thing"
GROVE = (0, -11.4) # The ground under the whale's breast
POOL = (-14, -8)
ROOM = (14, -10) # The middle of the white room


def post(x, z, h=2.6, w=0.34): return hit(w, h, w, x, 0, z)
def ringed(n, r, h, d):
    wide = 2 * r * math.tan(math.pi / n)
    return [b(wide, h, d, r * math.sin(2 * math.pi * i / n), 0, r * math.cos(2 * math.pi * i / n), "none", turn=[0, 360 / n * i, 0], solid=True) for i in range(n)]


VERTEBRA = [[0, 0], [.13, 0], [.17, .03], [.145, .1], [.12, .2], [.145, .3], [.17, .37], [.13, .4], [0, .4]]
PALMS = [(-7.2, -3.0), (-2.7, -3.05), (2.9, -3.05), (7.2, -2.7), (-7.2, 5.6), (-2.2, 5.75), (3.0, 5.75), (7.2, 5.6)]
CARD_POST = [cyl(.05, 1.02, 0, 0, 0, OAK), b(.09, .03, .09, 0, 1.0, 0, OAK)]


def yardstick(w, x, y, z, turn): return b(w, .012, .035, x, y, z, PINE, turn=turn)


PROPS = {
    "moby_bower_carpet": prop([b(15.74, .012, 9.66, 0, 0, 0, "moby_bower_carpet")]),
    "moby_bower_shore": prop([b(11.74, .012, 16.0, 0, 0, 0, "moby_bower_shore")]),
    # The skeleton is walked into from the tail end, between the last ribs.
    "moby_bower_grove": prop([
        hit(2.0, 2.4, 2.0, -4.2, 0.9, 0), hit(1.9, .55, .66, -6.15, .9, 0), hit(.5, .95, 1.9, -6.35, 0, 0), hit(.5, .95, 1.9, -3.95, 0, 0),
        *[hit(.8, 2.2, .08, -2.0, 0, q * .82) for q in (-1, 1)], *[hit(2.6, 2.2, .08, -.3, 0, q * 1.2) for q in (-1, 1)], *[hit(.7, 2.2, .08, 1.3, 0, q * .94) for q in (-1, 1)],
        *[hit(.2, 2.2, .2, x, 0, z) for x, z in ((3.55, 0), (5.05, .1), (6.2, .4))], b(2.2, .5, .1, 6.3, .95, .6, "none", turn=[0, -22, 0], solid=True),
        *[post(x, z) for x, z in PALMS], hit(3.3, .5, .66, -.1, 0, -2.45), hit(15.7, 3.0, .3, 0, 0, -3.5), 
    ], script="moby/bower_grove", merge=False, seats=[{"at": [-.4, .34, -2.45], "yaw": 0, "size": [.7, .8, .8]}]),
    "moby_bower_altar": prop([], script="moby/bower_altar"),
    "moby_bower_measures": prop([], script="moby/bower_measures"),
    "moby_bower_sights": prop([], script="moby/bower_sights"),
    "moby_bower_rods": prop([], script="moby/bower_rods"),
    "moby_bower_loom": prop([hit(2.1, 1.9, .42, 0, 0, -.1), hit(1.4, 1.9, .06, -1.77, 0, -.42)], script="moby/bower_loom"),
    "moby_bower_marbles": prop([], script="moby/bower_marbles"),
    "moby_bower_arm": prop([
        s(2.3, .05, .56, .1, .84, 0, TIMBER, r=.012), *[s(.09, .84, .09, x, 0, z, BEAM, r=.012) for x in (-.93, 1.13) for z in (-.2, .2)],
        b(2.0, .05, .05, .1, .3, 0, BEAM, r=.01), *[b(.05, .05, .42, x, .3, 0, BEAM, r=.01) for x in (-.93, 1.13)],
        *[prism([[-.11, 0], [.11, 0], [.11, .075], [.06, .035], [-.06, .035], [-.11, .075]], .05, x, .89, 0, PINE, turn=[0, 90, 0]) for x in (-.42, .22)],
        lathe([[0, 0], [.03, 0], [.034, .02], [.02, .045], [.022, .055], [0, .055]], .74, .89, .16, "#1a1c22 r0.3"), tube([[0, 0, 0], [.02, .1, 0], [.05, .2, .01]], .003, WHITE, .74, .92, .16),
    ], script="moby/bower_arm"),
    "moby_bower_notebook": {"scene": "res://game/props/moby/bower_notebook.tscn", "boxes": []},
    "moby_bower_log": prop([ # A split log on two bones of the back
        b(2.3, .11, .42, 0, .40, 0, "moby_beam", r=.05, solid=True), *[lathe(VERTEBRA, x, 0, 0, BONE, 12, solid=True) for x in (-.75, .75)],
    ], seats=[{"at": [x, .51, 0], "yaw": 0, "size": [.95, .9, .5]} for x in (-.58, .58)]),
    "moby_bower_stool": prop([lathe(VERTEBRA, 0, 0, 0, BONE, 16, solid=True), lathe([[0, 0], [.17, 0], [.19, .03], [.15, .06], [0, .065]], 0, .39, 0, "#8a7350 r0.95")],
        seats=[{"at": [0, .45, 0], "yaw": 0, "size": [.45, .8, .45]}]),
    "moby_bower_drum": prop([ # A carved block by the skull, with what is left of the yard-sticks
        lathe([[0, 0], [.27, 0], [.29, .04], [.25, .08], [.23, .3], [.25, .5], [.29, .54], [.29, .6], [0, .6]], 0, 0, 0, BEAM, solid=True),
        *[b(.05, .16, .02, .235 * math.sin(a), .22, .235 * math.cos(a), PINE, turn=[0, math.degrees(a), 0]) for a in [i * math.pi / 6 for i in range(12)]],
        yardstick(.46, .10, .012, .42, [0, 34, 0]), yardstick(.30, -.28, .012, .33, [0, -62, 0]), yardstick(.38, .36, .012, .14, [0, 100, 0]), yardstick(.22, -.02, .024, .38, [0, 12, 0]),
        yardstick(.74, -.42, .33, .05, [0, 20, 62]),
    ]),
    "moby_bower_post": prop(CARD_POST),
    # The pool
    "moby_bower_pool": prop(ringed(16, 3.22, .5, .5), script="moby/bower_pool",
        seats=[{"at": [3.18 * math.sin(a), .5, 3.18 * math.cos(a)], "yaw": math.degrees(a) + 180, "size": [.7, .9, .45]} for a in [math.pi / 4 + i * math.pi / 2 for i in range(4)]]),
    "moby_bower_armada": prop([], script="moby/bower_armada"),
    "moby_bower_bench": prop([ # Drift timber on two vertebrae
        b(2.9, .12, .46, 0, .39, 0, WHARF_PLANK, r=.05, solid=True), *[lathe(VERTEBRA, x, 0, 0, BONE, 14, solid=True) for x in (-1.0, 1.0)],
        *[cyl(.035, .012, x, .505, z, IRON) for x in (-1.32, 1.32) for z in (-.12, .12)],
    ], seats=[{"at": [x, .51, 0], "yaw": 0, "size": [.9, .9, .5]} for x in (-.95, 0, .95)]),
    "moby_bower_lance": prop([
        *[s(.1, 1.2, .1, x, 0, -.05, BEAM, r=.015) for x in (-.85, .85)], b(2.1, .14, .05, 0, .72, -.05, BEAM, r=.012), b(2.1, .14, .05, 0, 1.02, -.05, BEAM, r=.012),
        *[tube([[0, 0, 0], [0, .0, .10], [0, .035, .125]], .012, BONE, x, .905, -.03) for x in (-.6, .1, .6)],
        *[b(.34, .06, .34, x, 0, -.05, BEAM, r=.02) for x in (-.85, .85)],
    ], script="moby/bower_lance"),
    "moby_bower_drugg": prop([ # "Two thick squares of wood of equal size are stoutly clenched together"
        *[b(.62, .09, .62, 0, .0 + .09 * i, 0, "moby_hull", r=.02, turn=[0, 90 * i, 0], solid=True) for i in range(2)], cyl(.07, .02, 0, .18, 0, IRON),
        *[cyl(.03, .01, x, .18, z, IRON) for x in (-.22, .22) for z in (-.22, .22)],
        *[tube([[(.30 - .02 * k) * math.cos(i * math.pi / 8) , .01 + .024 * k, (.30 - .02 * k) * math.sin(i * math.pi / 8)] for i in range(17)], .013, ROPE, .62, 0, .16) for k in range(4)],
        tube([[0, .19, 0], [.12, .21, .03], [.3, .09, .08], [.38, .05, .14]], .013, ROPE),
    ]),
    "moby_bower_waif": prop([ # The pennoned pole that says whose a whale is, stuck in the sand with nothing under it
        s(.2, .5, .2, 0, 0, 0, "none"), cyl(.035, 2.6, 0, -.05, 0, OAK, turn=[4, 0, -7]), lathe([[0, 0], [.34, 0], [.2, .07], [.06, .12], [0, .13]], 0, -.01, 0, SAND),
        prism([[0, 0], [.62, .1], [.44, .19], [.62, .3], [0, .38]], .008, .29, 2.06, .165, "#7c3a30 r0.9", turn=[4, 0, -7]),
    ]),
    "moby_bower_stones": prop([sph(.7, .42, .55, 0, -.1, 0, ROCK), sph(.4, .26, .36, .46, -.05, .2, ROCK), sph(.26, .16, .22, -.42, -.03, .24, ROCK),
        *[lathe([[0, 0], [.035, .0], [.05, .015], [.03, .04], [0, .06]], x, 0, z, "#cfc3a4 r0.6", 9, turn=[0, a, 20]) for x, z, a in ((.1, .42, 0), (.3, .5, 70), (-.18, .46, 200))], hit(.7, .3, .5, 0, 0, 0)]),
    # The white room. Its things all belong to one kind of prop, told apart by `kind`.
    "moby_bower_white_room": prop([hit(.4, .95, .4, 2.15, 0, -4.15)], script="moby/bower_white"),
    "moby_bower_saddle": prop([hit(.7, 1.05, .6, 0, 0, 0)], script=THING, seats=[{"at": [0, 1.17, -.02], "yaw": 0, "size": [.8, 1.3, .8]}]),
    "moby_bower_bird": prop([], script=THING),
    "moby_bower_sea": prop([b(2.62, .58, 1.1, 0, 0, 0, "none", turn=[0, 45 * i, 0], solid=True) for i in range(4)], script=THING),
    "moby_bower_robe": prop([hit(2.0, 1.8, .2, 0, 0, -.05)], script=THING),
    "moby_bower_colt": prop([hit(1.1, 1.3, .36, 0, 0, 0)], script=THING),
    "moby_bower_veil": prop([hit(.44, 1.6, .44, 0, 0, 0)], script=THING),
    "moby_bower_flowers": prop([hit(.4, .95, .4, 0, 0, 0)], script=THING),
    "moby_bower_bowl": prop([hit(.4, .95, .4, 0, 0, 0), hit(.44, .9, .26, -.75, 0, 0)], script=THING),
    "moby_bower_flag": prop([hit(.36, 2.0, .36, 0, 0, 0)], script=THING),
    "moby_bower_table": prop([hit(.46, .58, .46, 0, 0, 0)], script=THING),
    "moby_bower_chair": prop([hit(.96, .42, .8, 0, 0, -.06), hit(.96, .95, .22, 0, 0, -.42)], script=THING, seats=[{"at": [0, .46, .02], "yaw": 0, "size": [.9, 1.0, .85]}]),
    "moby_bower_salt": prop([hit(.5, .42, .4, 0, 0, 0)], script=THING, seats=[{"at": [0, .44, 0], "yaw": 0, "size": [.55, .8, .5]}]),
    "moby_bower_easel": prop([hit(.9, 1.9, .3, 0, 0, -.2), hit(.24, 1.3, .24, -.95, 0, .25)], script="moby/bower_easel"),
    "moby_bower_book": prop([hit(.62, 1.02, .42, 0, 0, 0)], script="moby/bower_book"),
}


def white(id, kind, x, z, yaw=0, is_=None, y=None): return {**P("bower_white_" + id, "moby_bower_" + kind, x, z, yaw, y), **({"set": {"kind": is_}} if is_ else {})}


def place():
    x, z = GROVE
    px, pz = POOL
    props = on(DEEP,
        P("bower_carpet", "moby_bower_carpet", -0.0, -10.0), P("bower_measures", "moby_bower_measures", x, z), P("bower_grove", "moby_bower_grove", x, z),
        P("bower_altar", "moby_bower_altar", x, z), P("bower_sights", "moby_bower_sights", x, z),
        P("bower_rods", "moby_bower_rods", -6.7, -6.75, 200), P("bower_arm", "moby_bower_arm", -4.75, -5.75, 180),
        P("bower_notebook", "moby_bower_notebook", -5.62, -5.78, 176, .893),
        P("bower_marbles", "moby_bower_marbles", -.3, -7.0), P("bower_log", "moby_bower_log", -.3, -5.75, 180), P("bower_stool", "moby_bower_stool", x - 1.35, z - .4, 270),
        P("bower_loom", "moby_bower_loom", 4.3, -5.95, 180),
        P("bower_prices_post", "moby_bower_post", x - 3.45, z + 1.9), {**P("bower_prices", "document", x - 3.45, z + 1.95, 0, 1.22), "set": {"text": "moby_bower/prices", "standing": True, "fixed": True}},
        P("bower_drum", "moby_bower_drum", x - 6.3, z + 1.75), {**P("bower_minutes", "document", x - 6.3, z + 1.75, 12, .602), "set": {"text": "moby_bower/minutes"}},
        # The still pool
        P("bower_shore", "moby_bower_shore", -13.97, -6.83), P("bower_pool", "moby_bower_pool", px, pz), P("bower_armada", "moby_bower_armada", px, pz),
        P("bower_bench_north", "moby_bower_bench", -14, -14.2), P("bower_bench_west", "moby_bower_bench", -19.2, -8, 90),
        P("bower_lance", "moby_bower_lance", -17.4, .75, 180), P("bower_drugg", "moby_bower_drugg", -18.7, -1.7, 25), P("bower_waif", "moby_bower_waif", -9.2, -1.4, 160),
        P("bower_stones_1", "moby_bower_stones", -18.6, -13.6, 40), P("bower_stones_2", "moby_bower_stones", -9.1, -13.7, 200), P("bower_stones_3", "moby_bower_stones", -9.0, .2, 120, scale=.8),
        P("bower_lake_post", "moby_bower_post", -11.8, -2.6), {**P("bower_lake", "document", -11.8, -2.55, 0, 1.22), "set": {"text": "moby_bower/lake", "standing": True, "fixed": True}},
        # The white room. The room itself comes first, because the rest take their paint from it.
        white("room", "white_room", *ROOM), white("sea", "sea", *ROOM, 0, "sea"), white("bird", "bird", *ROOM, 0, "albatross"),
        white("saddle", "saddle", 10.2, -12.9, 30, "saddle"), white("flag", "flag", 9.0, -14.2, 330, "flag"), white("veil", "veil", 13.2, -14.0, 0, "veil"),
        white("colt", "colt", 17.0, -12.9, 0, "colt"), white("robe", "robe", 18.95, -12.6, 270, "robe"),
        white("flowers", "flowers", 9.05, -6.2, 0, "flowers"), white("stones", "bowl", 13.58, -5.78, 0, "stones"),
        white("globe", "table", 18.75, -9.28, 0, "globe"), white("music", "table", 9.0, -10.55, 90, "music"),
        white("chair_1", "chair", 18.8, -8.35, 270, "chair"), white("chair_2", "chair", 18.8, -10.25, 270, "chair"),
        white("salt_1", "salt", 16.4, -9.0, 250, "salt"), white("salt_2", "salt", 12.2, -11.7, 40, "salt"), white("salt_3", "salt", 9.1, -11.5, 80, "salt"),
        white("easel", "easel", 18.6, -6.1, 270), white("book", "book", 11.4, -6.0, 180),
    )
    lights = on(DEEP,
        Lt("bower_arm_light", -4.75, -6.7, 2.6, (.2, .2), 1.0, 3.5, "#ffe6b0", panel=False), *[Lt(f"bower_leaves_{i}", a, c, 4.6, (.3, .3), e, 6.5, "#d6dc92", panel=False) for i, (a, c, e) in enumerate(((-5, -7.6, 1.7), (0, -7.6, 1.9), (5, -7.6, 1.7), (4.5, -12.8, 1.2), (-1, -13.4, 1.0)))],
        Lt("bower_pool_glow", px, pz, 1.5, (.4, .4), 1.8, 7.5, BENEATH, panel=False), Lt("bower_shore_glow", -13.8, -.6, 2.6, (.3, .3), 2.0, 6, BENEATH, panel=False), Lt("bower_shore_west", -18.2, -2.5, 2.2, (.3, .3), 1.4, 5, BENEATH, panel=False),
        *[Lt(f"bower_white_{i}", a, c, 4.4, (.4, .4), .8, 8, "#f2f4f6", panel=False) for i, (a, c) in enumerate(((11.5, -10), (16.5, -10)))],
    )
    return {"props": props, "lights": lights}


def V(name, x, z, yaw, pitch=0, **k): return {"name": name, "level": 53, "at": [x, k.pop("y", 1.67), z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("bower", -7.2, -7.6, 300, 2), V("bower_east", 7.3, -7.6, 62, 2), V("inside", 2.4, -11.3, 90, 4), V("skull", -6.7, -8.2, 330, -4), V("south", -3.2, -9.2, 200, -10),
    V("loom", 4.3, -7.6, 180, -12), V("arm", -4.75, -6.75, 180, -30), V("ceiling", 0, -8.2, 20, 45), V("tail", 6.6, -8.6, 20, -8),
    V("nursery", -13.6, .6, 0, -10), V("pool", -14, -4.4, 0, -32), V("nursery_south", -14, -13.0, 180, -6), V("lance", -16.6, -1.2, 160, -14), V("pool_down", -11.6, -5.6, 45, -48),
    V("white", 15.5, -5.7, 20, -4), V("white_west", 18.0, -11.4, 100, -4), V("white_saddle", 11.6, -10.9, 40, -14), V("white_colt", 15.2, -11.4, 310, -8), V("white_easel", 16.7, -7.4, 235, -8), V("white_book", 11.4, -7.0, 180, -26), V("white_flowers", 10.6, -8.2, 140, -14),
    V("white_sea", 14, -7.6, 0, -24),
    *[V(name, x, z, 0, station=f"Generated/Props/{prop}/Station", use=True) for name, prop, x, z in (("loom_use", "BowerLoom", 4.3, -7.3), ("marbles_use", "BowerMarbles", -.3, -8.2), ("forehead", "BowerSights", -4.6, -13.6),
        ("pool_use", "BowerPool", -14, -3.8), ("globe_use", "BowerWhiteGlobe", 17.8, -9.2), ("easel_use", "BowerWhiteEasel", 17.2, -6.1), ("book_use", "BowerWhiteBook", 11.4, -7.0))],
]
