"""The choir of the cathedral, on level 76: the stalls, the crossing, the sanctuary and the south aisle beside
them. Run cathedral.py, not this.

The carved models come from tools/cathedral/choir_models.py, the scanned statues and carvings from choir_finds.py
beside it, the altarpiece, the frontal and the music's pages from choir_art.py, and the singing from
tools/audio/cathedral_choir.py. The desk, the stalls and
the voices count on where each other stand: see PLACES in choir_desk.gd before moving any of them.
"""
from cathedral_kit import *

C, SCRIPT = "cathedral_choir_", "cathedral/choir_"
GILDED, WAXEN, SHADE = "cathedral_choir_gilt", "cathedral_choir_wax", "cathedral_choir_shade"
CRIMSON, GOLD_BRAID, FIGURES = "#6d1822 r0.95", "#b28840 r0.6 m0.3", "cathedral_choir_figures"
LOW, STEP_UP, ALTAR_UP = 0.15, 0.30, 0.45 # The sanctuary's steps
ROW, PITCH = 5.36, 0.66 # How long a row of stalls is, and from seat to seat
PLATFORM = 0.12
NORTH_BACK, SOUTH_BACK, ROW_X = 5.42, 10.88, 5.64


def model_of(name, *a, **k): return cut(f"choir_{name}", *a, **k)


def stalls():
    """One side: the platform and its seats, the desk, and the children's bench before it. The seats that tip are the script's."""
    q = [s(ROW + 0.10, PLATFORM, 1.40, 0, 0, 0.70, BOARDS), b(ROW + 0.14, 0.03, 0.03, 0, PLATFORM - 0.03, 1.40, OAK, r=0.01)]
    q += [hit(ROW, 1.30, 0.07, 0, PLATFORM, 0.03), hit(ROW - 0.08, 0.40, 0.34, 0, PLATFORM, 0.22), hit(ROW, 0.92, 0.26, 0, PLATFORM, 1.25)]
    q += [hit(0.09, 1.0, 0.52, side * (ROW / 2 - 0.01), PLATFORM, 0.27) for side in (-1, 1)]
    q += [b(ROW - 0.08, 0.06, 0.05, 0, PLATFORM + 0.36, 0.06, OAK), b(ROW - 0.08, 0.36, 0.03, 0, PLATFORM, 0.09, OAK)] # What the seats hinge on
    # The bench
    q += [b(5.0, 0.04, 0.33, 0, 0.40, 1.60, OAK, r=0.012), b(4.8, 0.07, 0.03, 0, 0.33, 1.70, OAK), hit(5.0, 0.44, 0.30, 0, 0, 1.60)]
    q += [b(0.05, 0.40, 0.28, x, 0, 1.60, OAK) for x in (-2.35, -0.8, 0.8, 2.35)]
    # A candle for each two singers, in a brass gallery
    for i in range(8):
        x = (i - 3.5) * 0.68
        q += [lathe([[0, 0], [.034, 0], [.036, .006], [.014, .012], [.014, .03], [0, .03]], x, PLATFORM + 0.984, 1.385, GILDED, 12), cyl(0.022, 0.058, x, PLATFORM + 1.012, 1.385, WAXEN)]
    # Books that are shut, on the desk's slope and on the bench
    slope = (ROW, .025, .30, 0, PLATFORM + 0.933, 1.265)
    q += [rested(name, slope, -12, x, v, 180 + yaw) for name, x, v, yaw in (("Anthems", -2.0, .0, 6), ("HymnRed", .05, -.015, 1), ("Anthems", 2.2, .0, -4))]
    q.append(laid("HymnGreen", -1.55, .44, 1.60, 204))
    arms = [model_of("stall_arm", (i - 3) * PITCH, PLATFORM, 0.035) for i in range(7)]
    ends = [model_of("stall_end", side * (ROW / 2 - 0.02), PLATFORM, 0.0) for side in (-1, 1)]
    places = [{"at": [rn((i - 2.5) * 0.80), 0.44, 1.60], "size": [0.70, 1.0, 0.36]} for i in range(6)]
    return prop(q, models=[model_of("stall_back", 0, PLATFORM, 0), model_of("desk", 0, PLATFORM, 1.10)] + arms + ends, script=SCRIPT + "stalls", seats=places)


def conductor():
    """Dr. Hale's desk. The conductor stands on its +Z side."""
    q = [s(.60, .06, .50, 0, 0, 0, OAK, r=.012), b(.50, .05, .40, 0, .06, 0, OAK, r=.01), hit(.56, 1.0, .40, 0, .06, 0)]
    q += [lathe([[0, 0], [.09, 0], [.10, .03], [.06, .07], [.045, .12], [.075, .22], [.05, .34], [.042, .50], [.065, .54], [.05, .57], [0, .57]], 0, .11, -.06, OAK, 16)]
    q += [b(.56, .025, .30, 0, .675, .05, OAK, r=.006), b(.56, .36, .02, 0, .70, -.10, OAK), b(.02, .36, .20, -.27, .70, 0, OAK), b(.02, .36, .20, .27, .70, 0, OAK)]
    q += [b(.62, .025, .42, 0, 1.09, 0, OAK, turn=[20, 0, 0], r=.006), b(.62, .035, .022, 0, 1.032, .20, OAK, turn=[20, 0, 0], r=.006), b(.62, .02, .05, 0, 1.18, -.19, OAK, r=.005)]
    q += [cyl(.10, .035, .20, .70, .08, "#b8b4a4 r0.35 m0.7"), cyl(.103, .014, .20, .733, .08, BLUE)] # Peppermints
    for side in (-1, 1):
        q += [lathe([[0, 0], [.03, 0], [.032, .006], [.012, .012], [.012, .03], [0, .03]], side * .28, 1.20, -.19, GILDED, 12), cyl(.02, .10, side * .28, 1.225, -.19, WAXEN), cyl(.012, .03, side * .28, 1.326, -.19, FLAME)]
    return prop(q, script=SCRIPT + "desk")


def platform():
    """Three steps up to the altar, each on three sides, with a worn lip. The last is the altar's own."""
    q = []
    for w, d, x, y, top in ((4.10, 5.40, 0, LOW, CHECKER), (3.75, 4.70, .175, STEP_UP, CHECKER), (2.10, 3.50, 1.0, ALTAR_UP, CHECKER)):
        q += [s(w, y, d, x, 0, 0, top), b(.05, .045, d + .04, x - w / 2 + .005, y - .046, 0, CARVED, r=.018)]
        q += [b(w, .045, .05, x, y - .046, side * (d / 2 - .005), CARVED, r=.018) for side in (-1, 1)]
    q += [b(.56, .008, 2.3, .30, ALTAR_UP, 0, CRIMSON, r=.003)] + [b(.03, .0095, 2.24, .30 + side * .245, ALTAR_UP, 0, GOLD_BRAID, r=.003) for side in (-1, 1)] # A carpet before the altar
    return prop(q)


def rail():
    """Half of the altar rail. People kneel on its -Z side."""
    q = [hit(2.06, .74, .14, 0, 0, 0)]
    for i in range(3):
        x = (i - 1) * .66
        q += [b(.62, .085, .27, x, 0, -.31, CRIMSON, r=.034)] + [b(.56, .008, .012, x, .040, -.31 + side * .134, GOLD_BRAID, r=.003) for side in (-1, 1)]
    return prop(q, models=[model_of("rail")], script=SCRIPT + "rail", merge=False, seats=[{"at": [rn((i - 1) * .66), .09, -.33], "size": [.60, .5, .36], "yaw": 0} for i in range(3)])


def bench(long, seats, back=True):
    """A plain oak bench whose sitters face +Z, with its back at z = 0."""
    q = [s(long, .045, .38, 0, .415, .22, OAK, r=.012), b(long - .1, .08, .025, 0, .34, .37, OAK)] + [b(.05, .415, .34, side * (long / 2 - .10), 0, .22, OAK) for side in (-1, 1)] + [hit(long, .42, .34, 0, 0, .22)]
    if back:
        q += [b(long, .10, .024, 0, y, .025, OAK, r=.006) for y in (.62, .80)] + [b(.05, .95, .045, side * (long / 2 - .10), 0, .025, OAK, r=.01) for side in (-1, 1)]
    return prop(q, seats=[{"at": [rn((i - (seats - 1) / 2) * .62), .46, .22], "size": [.58, .95, .44]} for i in range(seats)])


def chest():
    q = [s(1.60, .06, .56, 0, 0, .31, OAK), b(1.58, .678, .035, 0, .06, .572, OAK), b(1.58, .678, .035, 0, .06, .048, OAK), b(.035, .678, .50, -.772, .06, .31, OAK), b(.035, .678, .50, .772, .06, .31, OAK), b(1.52, .02, .50, 0, .37, .31, "#4a4238 r0.95")]
    q += [hit(1.60, .38, .54, 0, 0, .31), hit(1.60, .70, .05, 0, 0, .05), hit(.05, .70, .54, -.77, 0, .31), hit(.05, .70, .54, .77, 0, .31)]
    q += [b(.05, .66, .008, x, .06, .595, IRON_MAT) for x in (-.68, .68)] + [b(.12, .14, .008, 0, .54, .595, IRON_MAT, r=.003)]
    for i in range(4): # Arches cut in the front, much rubbed
        q += recess(.135, .54, (-1.5 + i) * .29, .12, .5895)
    q += [b(1.66, .05, .60, 0, 0, .31, OAK, r=.012)]
    # The stool beside it
    q += [cyl(.36, .035, 1.12, .60, .29, OAK), hit(.32, .62, .32, 1.12, 0, .29)] + [b(.035, .61, .035, 1.12 + .12 * math.cos(a), 0, .29 + .12 * math.sin(a), OAK, turn=[-5 * math.sin(a), 0, 5 * math.cos(a)]) for a in (.6, 2.7, 4.8)]
    return prop(q, script=SCRIPT + "chest")


def standard():
    """A tall candle on the step."""
    return prop([lathe([[0, 0], [.13, 0], [.13, .02], [.10, .05], [.05, .08], [.028, .14], [.045, .19], [.024, .24], [.022, .62], [.042, .66], [.024, .70], [.021, 1.00], [.05, 1.03], [.075, 1.06], [.078, 1.075], [.03, 1.07], [.03, 1.09], [0, 1.09]], 0, 0, 0, IRON_MAT, 16),
        lathe([[0, 0], [.024, 0], [.0235, .43], [.018, .436], [0, .43]], 0, 1.085, 0, WAXEN, 12), hit(.18, 1.1, .18, 0, 0, 0)], script=SCRIPT + "standard", merge=True)


def press():
    q = [s(1.20, .12, .44, 0, 0, .22, OAK), hit(1.16, 1.14, .16, 0, .10, .09), hit(.05, 1.14, .40, -.57, .10, .21), hit(.05, 1.14, .40, .57, .10, .21), b(1.14, 1.06, .02, 0, .12, .02, DARKOAK), b(1.26, .05, .48, 0, 1.18, .23, OAK, r=.012), b(1.20, .04, .44, 0, 1.14, .21, OAK)]
    q += [b(.03, 1.04, .38, side * .575, .12, .20, OAK) for side in (-1, 1)] + [b(1.12, .02, .34, 0, y, .19, OAK) for y in (.46, .80)]
    for row, y in enumerate((.12, .48, .82)): # Part books and scores, standing with their backs out, some leaning at the end of a row
        x, k = -.545, 0
        while x < .47:
            name = ("Anthems", "Anthems", "HymnGreen", "Anthems", "Bible", "HymnBlue", "Anthems", "HymnRed")[(k + row * 3) % 8]
            if (k + row * 4) % 13 == 9:
                x += .05
            q.append(shelved(name, x, y, .285))
            x, k = x + PRINTED[name][1] + .0015, k + 1
    return prop(q, script=SCRIPT + "press")


def pegs():
    return prop([b(1.78, .16, .025, 0, 1.56, .0125, OAK, r=.006), b(1.86, .035, .12, 0, 1.76, .06, OAK, r=.008)]
        + [cyl(.022, .09, (i - 2.5) * .31, 1.575, .055, OAK, turn=[80, 0, 0]) for i in range(6)] + [b(.17, .03, .002, (i - 2.5) * .31, 1.71, .0255, PAPER) for i in range(6)], script=SCRIPT + "pegs")


PROPS = {
    # The great crucifix stands on the screen's beam and faces the nave.
    C + "screen": prop([hit(1.55, 3.42, .12, side * 2.095, 0, 0) for side in (-1, 1)] + [hit(5.74, .55, .2, 0, 3.42, 0)], models=[model_of("screen"), model(FIGURES, 0, 3.81, 0, 180, only=["crucifix"])]),
    C + "stalls": stalls(), C + "conductor": conductor(),
    C + "candle_stand": prop([hit(.5, .5, .5, 0, 0, 0), hit(.2, 2.3, .2, 0, 0, 0)], models=[model_of("crown_foot")], script=SCRIPT + "candles"),
    C + "lectern": prop([hit(.56, 1.25, .46, 0, 0, 0)], models=[model_of("lectern")], script=SCRIPT + "lectern"),
    C + "steps": platform(),
    C + "altar": prop([hit(2.62, 1.0, .86, 0, 0, 0)], models=[model_of("altar"), model_of("tabernacle", 0, 1.0, -.22)], script=SCRIPT + "altar"),
    # Peter is on the left of whoever looks at the altar, and Paul on the right.
    C + "reredos": prop([hit(3.3, 3.0, .26, 0, 0, .13)] + [hit(.94, 3.0, .44, side * 2.06, 0, .22) for side in (-1, 1)], models=[model_of("reredos"), model(FIGURES, -2.0425, 1.105, .30, only=["peter"]), model(FIGURES, 2.0425, 1.105, .30, -25, only=["paul"])]),
    C + "rail": rail(),
    C + "throne": prop([hit(.82, 1.9, .06, 0, 0, .03), hit(.70, .44, .50, 0, 0, .30), hit(.09, .75, .60, -.38, 0, .30), hit(.09, .75, .60, .38, 0, .30), b(.64, .07, .46, 0, .455, .30, CRIMSON, r=.028)], models=[model_of("throne")], seats=[{"at": [0, .53, .30], "size": [.66, 1.2, .56]}]),
    C + "lamp": prop([], script=SCRIPT + "lamp"), C + "standard": standard(),
    C + "credence": prop([hit(.90, .86, .42, 0, 0, .21)], models=[model_of("credence")], script=SCRIPT + "credence"),
    C + "chest": chest(), C + "press": press(), C + "pegs": pegs(),
    C + "psalm_board": prop([b(2.62, .52, .030, 0, 0, .015, OAK), b(2.76, .055, .055, 0, .50, .0275, OAK, r=.014), b(2.80, .025, .075, 0, .55, .0375, OAK, r=.008), b(2.76, .055, .055, 0, -.035, .0275, OAK, r=.014)] + [b(.055, .50, .050, side * 1.345, .01, .025, OAK, r=.014) for side in (-1, 1)] + [b(.05, .10, .06, side * 1.0, -.11, .03, OAK, r=.012) for side in (-1, 1)] + [b(2.52, .006, .003, 0, y, .0315, GILT) for y in (.045, .475)] + [b(.006, .436, .003, side * 1.257, .045, .0315, GILT) for side in (-1, 1)]),
    C + "bench": bench(1.9, 3), C + "form": bench(1.5, 2, False),
}


def place():
    up = lambda id, kind, x, z, yaw, y, **k: P(id, C + kind, x, z, yaw, y, **k)
    props = on(NAVE,
        P("choir_screen", C + "screen", 1.9, MIDDLE, 90),
        P("choir_stalls_north", C + "stalls", ROW_X, NORTH_BACK), P("choir_stalls_south", C + "stalls", ROW_X, SOUTH_BACK, 180, carvings="angel,lion,ox,eagle,elephant,cherub,cherub_wings,leaves", back_part="tenor", bench_part="treble"),
        P("choir_desk", C + "conductor", 9.1, 7.05, 90),
        P("choir_candles", C + "candle_stand", 11.75, 9.95), P("choir_lectern", C + "lectern", 14.0, 6.35, 90),
        # The sanctuary
        P("choir_rail_north", C + "rail", 15.60, 6.39, 90), P("choir_rail_south", C + "rail", 15.60, 9.91, 90),
        P("choir_steps", C + "steps", 17.8, MIDDLE),
        up("choir_altar", "altar", 18.92, MIDDLE, -90, ALTAR_UP), up("choir_reredos", "reredos", 19.85, MIDDLE, -90, ALTAR_UP),
        up("choir_throne", "throne", 17.0, 5.86, 0, STEP_UP), up("choir_sedilia", "bench", 17.0, 10.44, 180, STEP_UP), up("choir_credence", "credence", 18.72, 10.46, 180, STEP_UP),
        up("choir_standard_north", "standard", 16.36, 6.85, 0, STEP_UP), up("choir_standard_south", "standard", 16.36, 9.45, 0, STEP_UP),
        up("choir_lamp", "lamp", 16.75, MIDDLE, 0, STEP_UP, cleat=[-1.45, 1.2, 2.68]),
        # The south aisle
        P("choir_chest", C + "chest", 19.69, 13.05, -90), P("choir_press", C + "press", 7.6, 14.85, 180), P("choir_pegs", C + "pegs", 5.7, 14.85, 180), P("choir_aisle_form", C + "form", 3.8, 14.80, 180),
        P("choir_aisle_bench", C + "bench", 15.0, 14.83, 180), P("choir_north_bench", C + "bench", 4.0, 5.12, 180),
    )
    props += [
        {**P("choir_card", "document", 19.83, 11.86, -90, 1.5, text="cathedral_choir/altar", standing=True), "storey": NAVE},
        paper("choir_hale", 3.25, 9.30, 196, 0.445, "cathedral_choir/hale", NAVE), paper("choir_leaflet", 3.3, 7.02, 12, 0.445, "cathedral_choir/seats", NAVE), paper("choir_words", 7.9, 9.31, 172, 0.445, "cathedral_choir/words", NAVE),
        {**P("choir_list", "document", 10.0, 14.83, 180, 1.55, text="cathedral_choir/list", standing=True), "storey": NAVE},
        paper("choir_evensong", 7.0, 7.02, 4, 0.445, "cathedral_choir/evensong", NAVE),
        {**P("choir_psalm_board", C + "psalm_board", 15.0, 14.85, 180, 1.72), "storey": NAVE},
        *[carve(f"choir_psalm_{i}", 15.0, 14.809, 180, 2.03 - 0.19 * i, line, h, NAVE, material=GILT, spacing=0.06, depth=0.006) for i, (line, h) in enumerate((("SERVE THE LORD WITH GLADNESS", 0.11), ("PSALM 100", 0.08)))],
    ]
    lights = [glow("choir_stall_glow_n", ROW_X, 6.9, 1.7, 0.5, 4.5, storey=NAVE), glow("choir_stall_glow_s", ROW_X, 9.4, 1.7, 0.5, 4.5, storey=NAVE), glow("choir_altar_glow", 18.0, MIDDLE, 2.6, 0.7, 6, storey=NAVE), glow("choir_aisle_glow", 12.4, 13.4, 2.4, 0.5, 5, storey=NAVE)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "stalls", "level": 76, "at": [9.4, 1.67, 8.3], "yaw": 90, "pitch": -4},
    {"name": "crossing", "level": 76, "at": [9.6, 1.67, 7.7], "yaw": 262, "pitch": 4},
    {"name": "sanctuary", "level": 76, "at": [14.6, 1.67, 9.0], "yaw": 280, "pitch": 6},
    {"name": "from_nave", "level": 76, "at": [-6.5, 1.67, 8.15], "yaw": 270, "pitch": 9},
    {"name": "seats", "level": 76, "at": [6.9, 1.6, 7.4], "yaw": 25, "pitch": -28},
    {"name": "aisle", "level": 76, "at": [11.0, 1.67, 12.8], "yaw": 120, "pitch": -4},
    {"name": "altar", "level": 76, "at": [16.9, 1.97, 9.0], "yaw": 290, "pitch": -8},
    {"name": "candles", "level": 76, "at": [10.2, 1.67, 8.6], "yaw": 228, "pitch": 2},
    {"name": "conduct", "level": 76, "at": [0, 1.67, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/ChoirDesk/Station", "use": True},
    {"name": "misericord", "level": 76, "at": [0, 1.67, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/ChoirStallsNorth/Station", "use": True, "call": ["_show", 2]},
    {"name": "misericord_south", "level": 76, "at": [0, 1.67, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/ChoirStallsSouth/Station", "use": True, "call": ["_show", 7]},
    {"name": "chest", "level": 76, "at": [17.6, 1.67, 12.6], "yaw": 262, "pitch": -14},
    {"name": "rood", "level": 76, "at": [-2.4, 1.67, 8.6], "yaw": 276, "pitch": 32},
    {"name": "reredos", "level": 76, "at": [17.3, 1.97, 8.15], "yaw": 270, "pitch": 8},
    {"name": "throne", "level": 76, "at": [17.6, 1.97, 8.4], "yaw": 12, "pitch": -8},
    {"name": "credence", "level": 76, "at": [18.0, 1.97, 8.9], "yaw": 205, "pitch": -20},
    {"name": "lectern", "level": 76, "at": [12.1, 1.67, 7.6], "yaw": 300, "pitch": -14},
    {"name": "rail", "level": 76, "at": [13.4, 1.67, 8.9], "yaw": 235, "pitch": -20},
    {"name": "speakers", "level": 76, "at": [6.4, 1.67, 8.0], "yaw": 160, "pitch": -4},
    {"name": "press", "level": 76, "at": [6.7, 1.67, 12.6], "yaw": 180, "pitch": -8},
]
