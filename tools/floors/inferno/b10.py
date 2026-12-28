"""B10, Limbo: a second lobby under the first, dark, with its lamps lit and nobody there. The middle of its floor is the shaft.

The lobby itself is in lobby.py, which B18 uses too. Beside the elevator are the music room (west) and the library (east)
of the penthouse.
"""
from floor_kit import *
import lobby

M, HIGH = lobby.LIMBO, 6.6
AMBER = "#ffbe7a"
LOOK = {"floor": "stone", "ceiling": "pent_plaster", "wall": "travertine", "outer": "travertine", "west": "pent_parquet", "east": "pent_parquet", "stairs": "marble_black", "rail": "#8f7145 r0.38 m0.6"}
MODELS = "res://art/models/"
POETS = {"mickiewicz": 0, "aurelius": .13, "roman": .10, "potulicki": 0}

PROPS, PLACES = lobby.walls(10, "limbo", M, HIGH, (1, 3, 5, 7))
PROPS |= {
    "inferno_b10_front": lobby.front(M, HIGH), "inferno_b10_ceiling": lobby.beams(M, HIGH, False), "inferno_b10_column": lobby.column(M, HIGH), "inferno_b10_desk": lobby.desk(M),
    "inferno_b10_clock": lobby.clock(M), "inferno_b10_surround": lobby.surround(M), "inferno_b10_doorway": lobby.surround(M, True), "inferno_b10_chandelier": lobby.chandelier(M, M["low"], stem=1.35),
    "inferno_b10_lintel": lobby.lintel(M), "inferno_b10_inlay": lobby.inlay(M),
    "inferno_b10_light": {"script": "res://game/props/inferno/b10_light.gd", "boxes": []},
    "inferno_b10_sound": {"script": "res://game/props/inferno/b10_sound.gd", "boxes": []},
}


def poet(name, up):
    made = [s(.46, .14, .46, 0, 0, 0, "marble_black"), s(.36, .92, .36, 0, .14, 0, "marble_green"), b(.40, .03, .40, 0, .14, 0, M["brass"]), b(.40, .03, .40, 0, 1.03, 0, M["brass"]), s(.46, .07, .46, 0, 1.06, 0, "marble_black")]
    if up:
        made += [b(.17, .07, .17, 0, 1.13, 0, "marble_black"), cyl(.05, up, 0, 1.18, 0, M["brass"])]
    return prop([*made, hit(.36, .7, .36, 0, 1.13, 0)], [{"scene": MODELS + "inferno_b10_poets/poets.glb", "at": [0, 1.13 + up, 0], "only": [name]}])


def table_lamp():
    """A lit lamp to stand on a table. Its light is the floor's."""
    return prop([cyl(.16, .02, 0, 0, 0, M["brass"]), cyl(.05, .30, 0, .02, 0, M["brass"]), lathe([(.19, 0), (.175, .09), (.12, .09)], 0, .27, 0, M["shade"], 20), lathe([(.145, 0), (.13, .075), (.08, .075)], 0, .36, 0, M["shade"], 20),
                 lathe([(.10, 0), (.085, .06), (.002, .06)], 0, .435, 0, M["shade"], 20), cyl(.02, .03, 0, .495, 0, M["brass"])])


def standing_lamp():
    return prop([cyl(.42, .03, 0, 0, 0, "marble_black"), cyl(.36, .025, 0, .03, 0, M["brass"]), s(.05, 1.5, .05, 0, .05, 0, M["brass"]), *[b(.012, 1.4, .07, 0, .08, 0, M["brass"], turn=[0, a, 0]) for a in (0, 90)],
                 lathe([(.05, 0), (.18, .06), (.20, .14)], 0, 1.52, 0, M["shade"], 24), lathe([(.17, 0), (.27, .06), (.29, .13)], 0, 1.62, 0, M["shade"], 24)])


def reading_table():
    """A side table with an empty place laid out on it."""
    return prop([cyl(.62, .035, 0, .52, 0, "marble_black", solid=True), cyl(.63, .012, 0, .508, 0, M["brass"]), cyl(.08, .5, 0, .02, 0, M["wood"]), cyl(.36, .025, 0, 0, 0, M["wood"])])


PROPS |= {f"inferno_b10_poet_{name}": poet(name, up) for name, up in POETS.items()}
PROPS |= {"inferno_b10_lamp_table": table_lamp(), "inferno_b10_lamp_floor": standing_lamp(), "inferno_b10_side_table": reading_table()}

PROPS["inferno_b10_casing"] = lobby.casing(M, HIGH)
PLACES += [P(f"b10_casing_{i + 1}", "inferno_b10_casing", x, z) for i, (x, z) in enumerate(lobby.PIERS)]
PLACES += [
    P("b10_front", "inferno_b10_front", 0, 1.4), P("b10_ceiling", "inferno_b10_ceiling", 0, 0), P("b10_inlay", "inferno_b10_inlay", 0, 0), P("b10_clock", "inferno_b10_clock", 0, 1.44, y=4.55),
    P("b10_doorway", "inferno_b10_doorway", 0, 1.41), P("b10_lifts", "inferno_b10_surround", -5.7, 1.41, rep=(2, 1, 11.4, 0)),
    P("b10_chandelier", "inferno_b10_chandelier", 0, 15, y=HIGH - .2 - 1.35),
    P("b10_lintel", "inferno_b10_lintel", 0, 22.75, y=4.35),
    # The words stand on both sides of the middle pier, which would hide some of them.
    *[P(f"b10_words_{i}", "raised_letters", x, 22.43, 180, y=4.92, text=words, height=.60, material="#e2b264 r0.35 m0.5 g0.6", depth=.05, font="deco", spacing=.03) for i, (x, words) in enumerate(((3.72, "ALL HOPE ABANDON,"), (-3.72, "YE WHO ENTER IN")))],
    P("b10_columns_west", "inferno_b10_column", -13.2, 7.25, rep=(1, 4, 0, 5.167)), P("b10_columns_east", "inferno_b10_column", 13.2, 7.25, rep=(1, 4, 0, 5.167)),
    # The desk and what lies ready on it. The lamp stands at its middle.
    P("b10_desk", "inferno_b10_desk", -4.6, 6.3), P("b10_lamp", "inferno_b10_light", -4.6, 5.86, y=1.121),
    P("b10_desk_chair", "library_chair", -4.6, 7.25, 185),
    P("b10_bell", "desk_bell", -3.5, 5.86, y=1.121), P("b10_book", "visitor_book", -5.8, 5.86, 0, y=1.121),
    P("b10_sound", "inferno_b10_sound", 0, 15),
]

# ---- Music, west of the elevator
PLACES += [
    P("b10_rug_music", "listening_rug", -12.8, -1.5), P("b10_console", "listening_console", -13, -4.48), P("b10_speakers", "listening_speaker", -14.5, -4.48, rep=(2, 1, 3.0, 0)),
    P("b10_couch", "listening_couch", -13, .35, 180), P("b10_music_table", "listening_table", -13, -1.1), P("b10_music_box", "listening_music_box", -13.2, -1.1, 20, y=.42),
    P("b10_piano", "salon_piano", -16.1, 4.6, 118), P("b10_piano_bench", "salon_piano_bench", -14.75, 5.1, 112),
    P("b10_cello", "listening_cello", -9.9, -3.7, -30), P("b10_cello_chair", "listening_player_chair", -9.4, -2.4, 215), P("b10_stand", "listening_stand", -10.5, -2.5, 60),
    P("b10_lamp_music", "inferno_b10_lamp_floor", -16.9, -4.0), P("b10_lamp_piano", "inferno_b10_lamp_floor", -17.2, 6.6), P("b10_music_chair", "listening_chair", -16.6, -2.2, 62),
]
# ---- The library, east
CASE = 1.19
PLACES += [P(f"b10_case_{i + 1}", "library_case", 9.02 + i * CASE, -4.63, number=20 + i, tilts=[], reads=[]) for i in range(8)]
PLACES += [P(f"b10_case_east_{i + 1}", "library_case", 17.63, -3.6 + i * CASE, -90, number=40 + i, tilts=[], reads=[]) for i in range(4)]
PLACES += [
    P("b10_ladder", "library_ladder_rail", 12.6, -4.63, reach=2.4, start=-.8), P("b10_rug_books", "library_rug", 12.9, -1.7), P("b10_table", "library_table", 12.9, -1.7),
    *[P(f"b10_reader_{i + 1}", "library_chair", x, z, yaw) for i, (x, z, yaw) in enumerate(((12.2, -2.55, 4), (13.7, -2.5, -8), (12.15, -.85, 182), (13.6, -.88, 172)))],
    P("b10_lamp_books", "inferno_b10_lamp_table", 12.0, -1.7, y=.762), P("b10_lamp_books_2", "inferno_b10_lamp_table", 13.8, -1.7, y=.762),
    P("b10_open_book", "library_book", 12.9, -1.35, 180, y=.762, text="penthouse_library/atlas", lies_open=True, cloth="#4a3420"), P("b10_glasses", "library_spectacles", 13.25, -1.45, 200, y=.762),
    P("b10_globe", "library_globe", 9.4, -.6, 20), P("b10_atlas", "library_atlas_stand", 16.4, .7, -120),
]
# ---- A study without walls, in the east aisle, and seats that wait along both
PLACES += [
    P("b10_rug_study", "study_rug", 15.6, 4.6, 90), P("b10_study_desk", "study_desk", 15.7, 4.6, 90), P("b10_study_chair", "study_chair", 16.75, 4.6, -92), P("b10_blotter", "study_blotter", 15.9, 4.6, 90, y=.782),
    P("b10_typewriter", "study_typewriter", 15.8, 4.6, 90, y=.793), P("b10_study_lamp", "inferno_b10_lamp_table", 15.6, 5.35, y=.782), P("b10_telephone", "study_phone", 15.8, 3.95, 82, y=.782),
]
for k, (side, z) in enumerate(((-1, 10.0), (-1, 20.2), (1, 10.0), (1, 20.2))):
    x, turn = side * 15.6, 90 * -side
    PLACES += [P(f"b10_seats_rug_{k + 1}", "library_rug", x, z, 90), P(f"b10_seat_{k + 1}_a", "library_club_chair", x + side * 1.15, z - 1.0, turn + 14 * side), P(f"b10_seat_{k + 1}_b", "library_club_chair", x + side * 1.15, z + 1.0, turn - 12 * side),
               P(f"b10_seat_table_{k + 1}", "inferno_b10_side_table", x + side * 1.2, z), P(f"b10_seat_lamp_{k + 1}", "inferno_b10_lamp_table", x + side * 1.2, z, y=.555)]
PLACES += [P(f"b10_row_{k + 1}", "library_club_chair", x, 27.6, 180 + v) for k, (x, v) in enumerate(((-3.1, 5), (-1.55, -3), (1.55, 4), (3.1, -6)))]
PLACES += [P("b10_row_lamp", "inferno_b10_lamp_floor", 0, 28.1)]
for (name, up), (x, z, yaw) in zip(POETS.items(), ((-9.0, 28.0, 172), (-5.6, 28.0, 184), (5.6, 28.0, 176), (9.0, 28.0, 188))):
    PLACES.append(P(f"b10_poet_{name}", f"inferno_b10_poet_{name}", x, z, yaw))
PLACES += [P("b10_palms", "salon_planter", -12.2, 27.6, rep=(2, 1, 24.4, 0)), P("b10_palms_north", "salon_planter", -8.6, 2.2, rep=(2, 1, 17.2, 0))]

L = lambda id, x, z, y, e, r, c=AMBER, **k: Lt("b10_" + id, x, z, y, (.3, .3), e, r, c, panel=False, **k)
LIGHTS = [
    L("front", 0, 4.0, 4.0, 1.9, 12), L("music", -14.4, -.6, 2.7, 1.9, 10), L("books", 12.9, -2.0, 1.7, 1.5, 7.5), L("study", 15.6, 5.0, 1.5, 1.0, 5.5),
    L("seats", -14.9, 10.0, 2.4, 1.5, 9.0, rep=(2, 2, 29.8, 10.2)), L("poets", 0, 27.6, 2.2, 1.2, 6.5), L("poets_west", -7.6, 26.4, 3.1, 1.1, 6.0), L("poets_east", 7.6, 26.4, 3.1, 1.1, 6.0),
    L("chandelier", 0, 15, 4.7, 1.8, 14, "#ffc98c"), L("words", 0, 19.4, 3.2, 3.0, 9, spot=66, pitch=22, yaw=180), L("head", -6.4, 24.4, 3.8, 2.0, 8.0),
]
VIEWS = [("door", (0, 2.0), 180, 3), ("desk", (-2.6, 3.4), 152, -10), ("lamp", (-4.1, 4.7), 157, -16), ("music", (-9.4, 2.6), 48, -3), ("library", (10.2, 2.6), -34, -3), ("aisle", (-10.4, 3), 180, 1), ("aisle_east", (15.4, 13.5), 0, 0),
         ("south", (12.4, 25.6), 90, 2), ("stairs", (-10, 25.2), -112, -6), ("back", (-3.4, 25.2), -6, 3), ("clock", (2.6, 7.6), 18, 12), ("down", (-5.85, 21.4), 0, -28), ("words", (-10.2, 11), 215, 8), ("poets", (-6.8, 25.2), 180, -4), ("up", (3.6, 9.4), 180, 40, -8.4)]
