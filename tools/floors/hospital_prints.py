"""Hale Memorial Hospital: the pictures on its walls. All of them are real and old: health posters,
trade cards, plates from books, the first X-ray photographs and pictures of other hospitals.

tools/hospital/prints.py fetches them, writes their cards and packs them into sheets. Every picture it
makes hangs in exactly one place here, which tests/test_hospital_prints.gd checks. A place is the
distance in meters from the left end of its wall, as seen from inside the room, and the height of the
picture's middle. The line of cobalt tile is at 1.4 m.
"""
from hospital_kit import *

KINDS = {"hospital_print": prop([], script="hospital/print")}  # Its `picture` is a name in data/hospital/prints.json.

# Each wall's left end, which way along it goes, and the yaw of what hangs on it.
WALLS = {
    "lobby_n": (-7.9, 1.4, 1, 0, 0), "lobby_e": (7.9, 1.4, 0, 1, -90),
    "passage_n": (4.1, -8.9, 1, 0, 0), "passage_e": (7.9, -8.9, 0, 1, -90), "passage_s": (7.9, -5.1, -1, 0, 180),
    "ward_n": (-19.85, 3.1, 1, 0, 0), "ward_e": (-8.1, 3.1, 0, 1, -90),
    "night_n": (-19.85, -2.9, 1, 0, 0), "night_s": (-8.1, 2.9, -1, 0, 180),
    "children_s": (19.85, -9.1, -1, 0, 180), "children_w": (4.1, -9.1, 0, -1, 90),
    "pharmacy_n": (-7.9, 9.1, 1, 0, 0), "pharmacy_w": (-7.9, 14.85, 0, -1, 90),
    "xray_n": (8.1, 6.1, 1, 0, 0), "xray_w": (8.1, 14.85, 0, -1, 90), "film_s": (19.85, 10.5, -1, 0, 180),
    "consulting_n": (8.1, -2.4, 1, 0, 0), "consulting_s": (19.85, 5.9, -1, 0, 180), "consulting_w": (8.1, 5.9, 0, -1, 90),
    "lab_w": (8.1, -2.6, 0, -1, 90), "lab_s": (19.85, -2.6, -1, 0, 180),
    "surgery_s": (3.9, -5.1, -1, 0, 180), "theater_s": (-7.15, -3.15, -1, 0, 180),
}

HUNG = {
    # Waiting, above the benches: the hospital would like you to become a nurse.
    "lobby_n": [("nurse_horseback", 1.7), ("become_nurse", 2.75), ("roll_call", 3.85), ("lifelong_job", 4.95), ("let_them_grow", 5.95),
                ("more_courtesy", 9.4), ("swim", 11.2), ("eat_fruit", 12.45, 1.85), ("summer_milk", 13.5)],
    "lobby_e": [("march_to_health", 4.05), ("keep_fit", 4.95)],
    "passage_n": [("safety_first", .5), ("healthy_skin", 3.32)],
    "passage_e": [("goggles", .65), ("keep_clean", 3.2, 1.8)],
    "passage_s": [("protect_hands", .75), ("work_with_care", 2.62)],
    "ward_n": [("rules_of_health", 1.2, 1.8), ("warm_milk", 3.95), ("check_ups", 4.72), ("health_points", 10.75, 1.8)],
    "ward_e": [("ward_1870", 6.2, 1.9), ("ward_1908", 10.3, 1.9)],
    "night_n": [("march_books", 1.95, 1.95), ("plenty_of_sleep", 2.8, 1.95), ("january_books", 3.65, 1.95),
                ("dry_clothes", 9.85, 1.8), ("foods_that_count", 10.5, 1.8), ("fun_off_the_job", 11.15, 1.8)],
    "night_s": [("eat_these", .45), ("good_breakfast", 1.24)],
    # Nursery rhymes over the nursery, then the zoo all along the ward.
    "children_s": [("willie_winkie", .8), ("miss_muffet", 1.55), ("beanstalk", 2.45, 1.85), ("snow_white", 3.3, 1.85),
                   ("birds_of_the_world", 5.0), ("elephant", 6.0), ("hippo", 7.0), ("herons", 8.0), ("penguins", 8.95), ("polar_bear", 9.9), ("jellyfish", 10.85), ("orangutan", 11.7)],
    "children_w": [("good_lunch", .5), ("good_grades", 1.25), ("panther", 2.8, 1.85), ("pet_show", 3.95, 1.95), ("kind_to_books", 4.75, 1.95)],
    "pharmacy_n": [("cat_boat", .45, 1.6), ("goldfish", .98, 1.6), ("lemon", 4.2, 1.7), ("yellow_dock", 4.76, 1.6)],
    "pharmacy_w": [("apothecary", 1.85, 1.7), ("foxglove", 2.5, 1.7), ("peppermint", 3.15, 1.7), ("hollyhock", 3.8, 1.7), ("valerian", 4.45, 1.7), ("mullein", 5.1, 1.7)],
    "xray_n": [("xray_1909", 1.0)],
    "xray_w": [("spool", 4.05), ("hand_with_ring", 4.75), ("two_hands", 5.45), ("frog", 6.15)],
    "film_s": [("century_maid", 2.85), ("ein_stein", 3.6)],
    "consulting_n": [("map_of_the_ear", 4.6), ("views_of_the_head", 5.6), ("rhinoceros", 7.5), ("thinking", 8.6)],
    "consulting_s": [("clean_teeth", 9.4), ("dental_care", 10.35)],
    "consulting_w": [("the_hand", 4.18, 1.75)],
    "lab_w": [("microscopes", 5.65)],
    "lab_s": [("microscopic_objects", .55), ("snowflakes", 1.2), ("fly", 3.4), ("vaccinated", 8.25)],
    "surgery_s": [("theatre_d", 1.95, 1.65)],
    "theater_s": [("four_skeletons", 11.45, 1.65), ("with_a_spade", 12.05, 1.65)],
}

PROPS = []
for wall, row in HUNG.items():
    x, z, dx, dz, yaw = WALLS[wall]
    for picture, along, *high in row:
        PROPS.append(P(f"prints_{picture}", "hospital_print", rn(x + dx * along), rn(z + dz * along), yaw, high[0] if high else 1.75, picture=picture))

LIGHTS = []

VIEWS = [
    view("prints_lobby_benches", -4, 4.6, 0, 0), view("prints_lobby_east", 4, 4.6, 0, 0), view("prints_lobby_xray", 4.6, 5.9, -90, 0),
    view("prints_passage_north", 6, -5.7, 0, 0), view("prints_passage_east", 4.7, -7, -90, 0), view("prints_passage_south", 6, -8.3, 180, 0),
    view("prints_ward_door", -16.2, 6.6, 0, 0), view("prints_ward_east", -11.6, 11.2, -90, 0), view("prints_ward_corner", -11, 6.2, -12, 0),
    view("prints_night_north_west", -17, .4, 0, 0), view("prints_night_north_east", -9.6, .4, 0, 0), view("prints_night_south", -9.3, 0, 180, 0),
    view("prints_children_nursery", 17.7, -12.2, 180, 0), view("prints_children_zoo_1", 13.2, -12.4, 180, 0), view("prints_children_zoo_2", 9.6, -12.6, 180, 0), view("prints_children_west", 7.4, -11.8, 90, 0),
    view("prints_pharmacy_north", -5.6, 12.2, 0, 0), view("prints_pharmacy_west", -4.6, 11.4, 90, 0),
    view("prints_xray_north", 9.3, 8.4, 0, 0), view("prints_xray_west", 11.2, 9.8, 90, 0), view("prints_film", 16.7, 8, 180, 0),
    view("prints_consulting_north", 14.6, .8, 0, 0), view("prints_consulting_south", 10, 2.8, 180, 0), view("prints_consulting_west", 11, 1.8, 90, 0),
    view("prints_lab_west", 10.4, -8, 90, 0), view("prints_lab_south", 18, -5.4, 180, 0), view("prints_lab_south_west", 11.6, -5, 180, 0),
    view("prints_surgery", 1.9, -8, 180, 0), view("prints_theater", -18.6, -5.8, 180, 0),
    view("prints_use_elephant", 13.8, -11, 180, station="Generated/Props/PrintsElephant/Station", use=True),
    view("prints_use_nurse", -6, 3.4, 0, station="Generated/Props/PrintsNurseHorseback/Station", use=True),
    view("prints_use_frog", 9.6, 8.7, 90, station="Generated/Props/PrintsFrog/Station", use=True),
]
