"""Room 4 on the upstairs corridor: let by the week."""
from floor_kit import *
from made_things import pillow, standing_book, stored
from haunted.corridor import WOOD, BRASS, UP, GAS, leg, legs, book, urn
from haunted.corridor_rooms import moved, chair

OCHRE_CLOTH, LINEN = "#b08a4a r0.95", "hotel_linen"
W, N, E, S = 12.78, -14.845, 19.845, -7.58


def brass_bed():
    """Made, with the corners tucked, and nobody has sat on it since."""
    p = [b(.96, .18, 1.94, 0, .34, 0, "#ded5bd r0.9", r=.05), *stored("cover_plum", 1.08, .558, 1.66, 0, 0, .18, kit="evening_things")]
    p += [b(1.02, .02, .3, 0, .553, -.45, "#ded5bd r0.9", r=.009), *pillow(.74, .18, .42, 0, .525, -.76), hit(1.0, .56, 1.98, 0, 0, 0)]
    for i in range(5):
        for j in range(4): p.append(sph(.12, .010, .12, -.36 + i * .18, .5545, -.12 + j * .28, "#c8a46a r0.95" if (i + j) % 2 else "#4a6a5a r0.95", sides=8))
    for z, h in ((-1.02, 1.3), (1.02, .92)):
        p += [lathe([[0, 0], [.022, 0], [.022, .03], [.016, .05], [.016, h], [.03, h + .01], [.034, h + .04], [.024, h + .07], [0, h + .08]], x, 0, z, BRASS, sides=16) for x in (-.5, .5)]
        p += [tube([[-.5, y, 0], [.5, y, 0]], .013, BRASS, z=z) for y in (.36, h - .06)] + [tube([[-.5, h - .3, 0], [-.35, h - .16, 0], [0, h - .1, 0], [.35, h - .16, 0], [.5, h - .3, 0]], .008, BRASS, z=z)]
        p += [tube([[x, .36, 0], [x, h - .06, 0]], .007, BRASS, z=z, sides=6) for x in (-.33, -.165, 0, .165, .33)] + [sph(.032, .032, .032, x, h - .15, z, BRASS, sides=10) for x in (-.165, 0, .165)]
        p.append(hit(1.04, h, .05, 0, 0, z))
    return p


def desk():
    p = [b(1.25, .035, .6, 0, .73, 0, WOOD, r=.01), b(1.15, .12, .5, 0, .61, 0, WOOD), hit(1.25, .76, .6, 0, 0, 0), b(.4, .08, .012, 0, .63, .252, "#3a2616 r0.6", r=.004), sph(.024, .024, .02, 0, .66, .268, BRASS, sides=10)] + legs(1.12, .46, .62, .026)
    p += [lathe([[0, 0], [.036, 0], [.04, .09], [.036, .09], [.032, .01], [0, .01]], -.5, .765, -.18, "#7a8f86 r0.3", sides=16)] + [tube([[-.5 + .008 * i, .775, -.18], [-.52 + .022 * i, .93, -.19 + .012 * (i % 2)]], .0035, m) for i, m in enumerate(("#c8a03a r0.6", "#7a2420 r0.6", "#2a4a6a r0.6"))]
    p += [b(.22, .02, .29, .42, .765, -.08, "#ece6d4 r0.9"), b(.2, .001, .003, .42, .786, -.18, "#24231f r0.9")]
    return p


def nightstand():
    return [b(.44, .03, .38, 0, .6, 0, WOOD, r=.008), b(.4, .16, .34, 0, .44, 0, WOOD), b(.34, .11, .012, 0, .465, .172, "#3a2616 r0.6", r=.004), sph(.022, .022, .02, 0, .51, .186, BRASS, sides=10), b(.38, .02, .32, 0, .16, 0, WOOD), hit(.44, .62, .38, 0, 0, 0)] + legs(.34, .28, .46, .02) + [lathe([[0, .631], [.17, .632], [.19, .628], [.15, .634], [0, .634]], 0, 0, 0, LINEN, sides=20)] + book(-.02, .18, .02, 10, "book_tan") + book(-.03, .208, .02, -6, "book_green")


def wardrobe():
    p = [b(1.1, .1, .56, 0, 0, 0, WOOD, r=.01), s(1.06, 1.95, .02, 0, .1, -.26, WOOD), b(1.06, .03, .5, 0, .1, 0, WOOD), b(1.06, .03, .54, 0, 2.0, 0, WOOD)] + [b(.03, 1.92, .53, x, .1, 0, WOOD) for x in (-.525, .525)]
    p += [b(1.18, .06, .62, 0, 2.02, .01, WOOD, r=.015), prism([[-.55, 0], [.55, 0], [.5, .06], [.25, .1], [.12, .2], [0, .23], [-.12, .2], [-.25, .1], [-.5, .06]], .03, 0, 2.08, .26, WOOD), hit(1.1, 2.1, .54, 0, 0, 0), tube([[-.51, 1.8, 0], [.51, 1.8, 0]], .011, BRASS)]
    for x, m in ((-.3, None), (-.12, "dress"), (.1, None), (.3, None)):
        p += [tube([[0, .16, 0], [.02, .19, 0], [0, .21, 0], [-.012, .19, 0]], .003, "steel", x, 1.62, 0), tube([[0, 0, -.18], [0, .14, 0], [0, 0, .18]], .008, "#8a6a42 r0.7", x, 1.62, 0)]
        if m: p += [lathe([[.19, 0], [.17, .02], [.09, .5], [.075, .62], [.1, .75], [.09, .98], [.03, 1.02], [0, 1.02]], x, .7, 0, "#4a2a4a r0.85", sides=20), sph(.12, .26, .16, x, 1.4, .15, "#4a2a4a r0.85", sides=10), sph(.12, .26, .16, x, 1.4, -.15, "#4a2a4a r0.85", sides=10)]
    p += [cyl(.32, .18, .28, .13, .02, "#c8b48a r0.8"), cyl(.335, .05, .28, .29, .02, "#b89a6a r0.8"), b(.335, .012, .02, .28, .34, .02, "#6a3a5a r0.8")]
    return p


def washstand():
    p = [b(.85, .03, .48, 0, .74, 0, "hotel_marble_white", r=.006), b(.85, .16, .02, 0, .77, -.23, "hotel_marble_white", r=.006), b(.8, .16, .42, 0, .58, 0, WOOD), b(.76, .02, .4, 0, .18, 0, WOOD), hit(.85, .77, .48, 0, 0, 0)] + legs(.74, .36, .6, .024)
    p += [lathe([[0, 0], [.07, 0], [.08, .02], [.18, .09], [.205, .11], [.195, .112], [.17, .09], [.07, .03], [0, .026]], -.14, .77, .02, "hotel_china", sides=28), lathe([[0, 0], [.055, 0], [.085, .05], [.09, .12], [.05, .22], [.045, .27], [.06, .31], [.052, .31], [.038, .27], [0, .26]], -.14, .8, .02, "hotel_china", sides=22), tube([[.045, .25, 0], [.12, .23, 0], [.12, .13, 0], [.085, .1, 0]], .009, "hotel_china", -.14, .8, .02)]
    p += [b(.09, .02, .06, .22, .77, .06, "hotel_china", r=.008), b(.065, .02, .04, .22, .785, .06, "#e8e0b8 r0.6", r=.009), tube([[-.36, .42, .24], [.36, .42, .24]], .008, BRASS), b(.3, .36, .02, .1, .2, .245, LINEN, r=.008), b(.3, .012, .021, .1, .24, .245, "#6a3a5a r0.9")]
    return p


def looking_glass():
    return [b(.44, .6, .02, 0, 0, .012, WOOD, r=.008), b(.36, .52, .004, 0, .04, .023, "chrome"), prism([[-.22, 0], [.22, 0], [.12, .07], [0, .1], [-.12, .07]], .02, 0, .59, .012, WOOD)]


def valise():
    p = [b(.5, .02, .36, 0, 0, 0, "#5a3a22 r0.6", r=.008), b(.5, .14, .015, 0, .01, .172, "#5a3a22 r0.6", r=.005), b(.5, .14, .015, 0, .01, -.172, "#5a3a22 r0.6", r=.005), b(.015, .14, .35, -.243, .01, 0, "#5a3a22 r0.6", r=.005), b(.015, .14, .35, .243, .01, 0, "#5a3a22 r0.6", r=.005), hit(.5, .16, .36, 0, 0, 0)]
    p += [b(.46, .004, .32, 0, .03, 0, "#c8b48a r0.9"), *stored("fold_cobalt", .28, .045, .22, -.11, .034, 0, 90, kit="hospital_clothes"), *stored("fold_cream", .26, .04, .2, -.11, .078, 0, 90, kit="hospital_clothes"), *standing_book(.16, .03, .12, .12, .035, -.08, "red", "lying"), b(.065, .02, .095, .16, .035, .07, "#1f3a5a r0.5", r=.003), b(.045, .001, .075, .16, .0555, .07, "#efe6cf r0.6")]
    p += [tube([[-.07, .1, .18], [-.06, .1, .21], [.06, .1, .21], [.07, .1, .18]], .009, "#3a2414 r0.5")] + [b(.03, .035, .008, x, .1, .182, BRASS, r=.003) for x in (-.16, .16)]
    return p


def luggage_stand(): return [tube([[sx * .24, 0, -.16], [sx * .24, .42, .16]], .014, WOOD) for sx in (-1, 1)] + [tube([[sx * .21, 0, .16], [sx * .21, .42, -.16]], .014, WOOD) for sx in (-1, 1)] + [b(.05, .004, .36, x, .425, 0, "#6a3a5a r0.9") for x in (-.15, 0, .15)] + [tube([[-.24, .42, z], [.24, .42, z]], .014, WOOD) for z in (-.16, .16)] + [hit(.5, .43, .36, 0, 0, 0)]


def rug(): return [b(2.6, .008, 1.8, 0, .001, 0, OCHRE_CLOTH), b(2.44, .003, 1.64, 0, .008, 0, "#4a2a4a r0.95"), b(2.3, .002, 1.5, 0, .0105, 0, OCHRE_CLOTH)] + [b(.03, .006, .012, -1.31 if i % 2 else 1.31, .001, -.85 + i * .053, "#e6dcc4 r0.95") for i in range(33)]


PROPS = {
    "haunted_corridor_lodger_bed": prop(brass_bed(), merge=True, seats=[{"at": [-.42, .56, .3], "yaw": -90, "size": [.4, .9, 1.4]}]),
    "haunted_corridor_lodger_desk": prop(desk(), merge=True), "haunted_corridor_lodger_nightstand": prop(nightstand(), merge=True),
    "haunted_corridor_lodger_chair": prop(chair("#6a3a5a r0.95"), merge=True, seats=[{"at": [0, .51, .02], "size": [.5, 1.1, .5]}]),
    "haunted_corridor_lodger_wardrobe": prop(wardrobe(), merge=True, script="haunted/corridor/wardrobe"),
    "haunted_corridor_lodger_washstand": prop(washstand(), merge=True), "haunted_corridor_lodger_glass": prop(looking_glass(), merge=True),
    "haunted_corridor_lodger_stand": prop(luggage_stand(), merge=True), "haunted_corridor_lodger_bag": prop(valise(), merge=True, script="haunted/corridor/valise"),
    "haunted_corridor_lodger_rug": prop(rug(), merge=True),
    "haunted_corridor_lodger_typewriter": json.loads((R / "data/props/hotel.json").read_text())["props"]["hotel_library_typewriter"] | {"script": "res://game/props/haunted/corridor/lodger_typewriter.gd"},
    "haunted_corridor_lodger_lamp": prop([], script="haunted/corridor/lodger_lamp", models=[model("vintage_oil_lamp", scale=.55, only=["vintage_oil_lamp", "vintage_oil_lamp_glass"])]),
    "haunted_corridor_lodger_diary": prop([*standing_book(.18, .029, .135, 0, 0, 0, "red", "lying", -90), b(.03, .032, .035, .06, -.0015, 0, "#4d1812 r0.6", r=.004), b(.02, .004, .022, .055, .03, 0, BRASS, r=.0015)], script="haunted/corridor/diary", merge=True),
    "haunted_corridor_lodger_tally": prop([], script="haunted/corridor/tally"),
    "haunted_corridor_lodger_glasses": prop([lathe([[.02, 0], [.022, 0], [.017, .06], [.013, .06]], x, 0, 0, BRASS, sides=16) for x in (-.024, .024)] + [b(.03, .006, .012, 0, .045, 0, BRASS), cyl(.012, .02, 0, .035, 0, "#141216 r0.4")] + [q for x in (-.024, .024) for q in (lathe([[.0215, 0], [.0235, 0], [.0235, .008], [.0215, .008]], x, .001, 0, "#c8a860 r0.2 m1", sides=16), lathe([[.0205, 0], [.0215, 0], [.018, .034], [.017, .034]], x, .012, 0, "#2a1418 r0.55", sides=16), cyl(.035, .002, x, .003, 0, "#20303a r0.05 m0.6"), lathe([[.011, 0], [.016, 0], [.016, .012], [.011, .012]], x, .058, 0, "#141216 r0.3", sides=16), cyl(.022, .002, x, .062, 0, "#20303a r0.05 m0.6"))], script="haunted/corridor/opera_glasses", merge=True),
}
PLACED = on(UP,
    P("corridor_lodger_bed", "haunted_corridor_lodger_bed", 19.25, -12.75), P("corridor_lodger_nightstand", "haunted_corridor_lodger_nightstand", 18.4, -13.9), P("corridor_lodger_lamp", "haunted_corridor_lodger_lamp", 18.33, -13.98, y=.634),
    P("corridor_lodger_diary", "haunted_corridor_lodger_diary", 18.5, -13.82, 20, y=.634), P("corridor_lodger_desk", "haunted_corridor_lodger_desk", 16.4, -14.45), P("corridor_lodger_chair", "haunted_corridor_lodger_chair", 16.4, -13.8, 180),
    P("corridor_lodger_typewriter", "haunted_corridor_lodger_typewriter", 16.3, -14.42, y=.765), P("corridor_lodger_rent", "document", 15.98, -14.3, 12, y=.768, text="haunted_corridor/rent_book", standing=False),
    P("corridor_lodger_glasses", "haunted_corridor_lodger_glasses", 16.86, -14.32, 30, y=.765), P("corridor_lodger_drapes", "hotel_curtains", 16.4, N, width=1.7, height=2.7, material="#8a6a3a r0.95"),
    P("corridor_lodger_wardrobe", "haunted_corridor_lodger_wardrobe", 13.08, -13.2, 90), P("corridor_lodger_washstand", "haunted_corridor_lodger_washstand", 13.05, -11.2, 90), P("corridor_lodger_glass", "haunted_corridor_lodger_glass", W, -11.2, 90, y=1.25),
    P("corridor_lodger_stand", "haunted_corridor_lodger_stand", 19.4, -11.1, -90), P("corridor_lodger_bag", "haunted_corridor_lodger_bag", 19.4, -11.1, -90, y=.43),
    P("corridor_lodger_rug", "haunted_corridor_lodger_rug", 16.6, -11.6), P("corridor_lodger_tally", "haunted_corridor_lodger_tally", 18.6, S, 180, y=1.55),
    P("corridor_lodger_patience", "hotel_card_patience", 14.4, -9.0), P("corridor_lodger_patience_chair", "haunted_corridor_lodger_chair", 14.4, -8.15, 180),
    P("corridor_lodger_bracket", "haunted_house_bracket", W, -9.7, 90, y=1.75, shines=True, energy=.9), P("corridor_lodger_bracket_b", "haunted_house_bracket", E, -10.2, -90, y=1.75),
    P("corridor_lodger_picture", "haunted_corridor_picture", E, -11.4, -90, y=1.75, work="walk_3"), P("corridor_lodger_rules", "document", 15.55, S, 180, y=1.5, text="haunted_corridor/lodgers", standing=True, fixed=True))
LIGHTS = on(UP, Lt("corridor_lodger_light_a", 13.4, -9.7, 1.95, e=.5, r=6.5, c=GAS, panel=False), Lt("corridor_lodger_light_b", 19.2, -10.2, 1.95, e=.35, r=5, c=GAS, panel=False), Lt("corridor_lodger_light_c", 18.4, -13.6, 1.2, e=.4, r=5, c=GAS, panel=False))
VIEWS = [{"name": "haunted_corridor_lodger", "level": 67, "at": [13.6, 1.6, -8.4], "yaw": -40, "pitch": -8}]
