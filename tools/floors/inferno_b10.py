"""B10, Limbo: the dark wood, the gate, the ferry, and the castle with the rooms of the penthouse in it.

The land is carved by tools/finale/land/b10.py, which also writes data/finale/b10.json: where
everything lies. The rooms' furniture is in inferno_b10_rooms.json, in the penthouse's own
coordinates, which HOUSE moves here.
"""
from finale_kit import *

PLACES = json.loads((R / "data/finale/b10.json").read_text())
ROOMS = json.loads((Path(__file__).parent / "inferno_b10_rooms.json").read_text())
HX, HZ = PLACES["house"]
AMBER, OUT = "#ffc07a", "cathedral_ashlar"
WINDOWS = (2.6, .4, .3, 2.95)
LEFT_OUT = {"model_plan_upper"} # There is no upper storey here.


def at(x, z):
    return [rn(x + HX), rn(z + HZ)]


def W(id, a, c, mat, openings=None, windows=None, **more):
    return wall(id, at(*a), at(*c), mat, openings, windows, **more)


def rm(id, rect, floor, ceiling, height=None):
    return room(id, at(*rect[:2]) + at(*rect[2:]), floor, ceiling, height)


def moved(item, **more):
    return {**item, "at": at(*item["at"]), **more}


def house():
    rooms = [rm("hall", [-8, -5, 8, 1.3], "cathedral_flags", "pent_walnut"), rm("tower_room", [-8, -15, -4.5, -5], "cathedral_flags", "pent_walnut"),
             rm("foyer", [-8, 1.3, 8, 4.3], "marble_black", "pent_plaster"), rm("salon", [-8, 4.3, 8, 15], "pent_parquet", "pent_plaster", 7.6),
             rm("listening_room", [-4.5, -15, 7.5, -5], "pent_parquet", "pent_plaster"), rm("study", [7.5, -15, 20, -5], "pent_parquet", "pent_plaster"),
             rm("passage", [8, -5, 12, 0], "marble_black", "pent_plaster"), rm("model_room", [12, -5, 20, 0], "pent_parquet", "pent_plaster"),
             rm("library", [8, 0, 20, 15], "pent_parquet", "pent_plaster")]
    tall = [{"id": f"window_{i + 1}", "kind": "window", "at": a, "width": 3.2, "height": 6.9, "sill": .3} for i, a in enumerate((2.6, 6.2, 9.8, 13.4))]
    walls = [W("north_tower", [-8, -15], [-4.5, -15], OUT, thickness=.3), W("north_listening", [-4.5, -15], [7.5, -15], OUT, windows=WINDOWS, thickness=.3),
             W("north_study", [7.5, -15], [20, -15], OUT, windows=WINDOWS, thickness=.3), W("south_library", [8, 15], [20, 15], OUT, windows=WINDOWS, thickness=.3),
             W("south_salon", [-8, 15], [8, 15], OUT, tall, thickness=.3, height=7.6), W("east_study", [20, -15], [20, -5], OUT, windows=WINDOWS, thickness=.3),
             W("east_model", [20, -5], [20, 0], OUT, thickness=.3), W("east_library", [20, 0], [20, 15], OUT, windows=WINDOWS, thickness=.3),
             W("west_tower", [-8, -15], [-8, -5], OUT, thickness=.3), W("west_hall", [-8, -5], [-8, 1.3], OUT, [gap("door", 3.15, 2.4, 3.4)], thickness=.3),
             W("hall_foyer", [-8, 1.3], [8, 1.3], "pent_walnut", [gap("way", 8, 1.2, 2.2)]), W("hall_north", [-8, -5], [8, -5], OUT, [gap("way", 1.75, 1.6, 2.5)]),
             W("hall_east", [8, -5], [8, 1.3], OUT), W("foyer_west", [-8, 1.3], [-8, 4.3], "pent_wallpaper"), W("salon_west", [-8, 4.3], [-8, 15], "pent_wallpaper", height=7.6),
             W("foyer_east", [8, 1.3], [8, 4.3], "pent_wallpaper", [gap("library_way", 1.5, 1.6, 2.5)]), W("salon_east", [8, 4.3], [8, 15], "pent_wallpaper", [gap("library_wide", 6.7, 2.4, 2.7)], height=7.6),
             W("salon_brow", [-8, 4.3], [8, 4.3], "pent_walnut", [gap("open", 8, 15.7, 3.6)], height=7.6),
             W("tower_listening", [-4.5, -15], [-4.5, -5], "pent_walnut", [gap("way", 5, 3, 2.7)]), W("listening_study", [7.5, -15], [7.5, -5], "pent_wallpaper", [door("door", 5)]),
             W("study_south", [8, -5], [20, -5], "pent_walnut", [door("door", 2)]), W("library_north", [8, 0], [20, 0], "pent_walnut", [door("door", 2), gap("hidden", 8, 1.2, 2.3)]),
             W("model_west", [12, -5], [12, 0], "pent_plaster")]
    props = [moved(q) for q in ROOMS["props"] if q["id"] not in LEFT_OUT]
    hall = {q["id"]: q for q in ROOMS["hall"]}
    # The chess table by the hall's east wall, and four pictures.
    for id in ("games_chess", "games_chess_chair_av", "games_chess_chair_ivy", "games_chess_note"):
        q = hall[id]
        props.append({**q, "at": at(q["at"][0] + 17.3 + 5.6, q["at"][1] + 13 - 2.2)})
    for id, x, z, yaw in (("collection_paris_rain", 7.9, -1.85, -90), ("collection_poppies", -2.6, -4.9, 0), ("collection_parliament", 1.2, -4.9, 0), ("collection_tightrope", 4.6, -4.9, 0)):
        props.append({**hall[id], "at": at(x, z), "yaw": yaw})
    props += [P("hall_rug", "salon_rug", *at(-3.2, -1.85), width=6.6, depth=2.2), P("hall_club_1", "library_club_chair", *at(3.2, 0.3), 200), P("hall_lamp_1", "library_lamp_floor", *at(4.3, 0.75)),
              P("hall_sconce_1", "listening_sconce", *at(-4.4, -4.9), 0, 1.9), P("hall_sconce_2", "listening_sconce", *at(-0.7, -4.9), 0, 1.9), P("hall_sconce_3", "listening_sconce", *at(3.0, -4.9), 0, 1.9),
              P("hall_sconce_4", "listening_sconce", *at(-3.6, 1.2), 180, 1.9), P("hall_bench", "passage_bench", *at(-3.6, 0.95), 180), P("tower_lamp", "library_lamp_floor", *at(-7.3, -14.2)),
              P("tower_chair", "library_club_chair", *at(-6.4, -13.6), 30), P("tower_seat_rug", "library_rug", *at(-6.25, -11.5), scale=.6)]
    props += [P(f"hall_pilaster_{i + 1}", "library_pilaster", *at(x, -4.9)) for i, x in enumerate((-5.2, -3.55, 0.25, 2.2, 5.9))] + [P("hall_palm_1", "salon_planter", *at(7.1, -4.1), 20), P("hall_palm_2", "salon_planter", *at(-7.2, 0.5), 130)]
    # There is no baked light, so each lamp does more than it did in the penthouse.
    lights = [moved(l, energy=round(l["energy"] * 1.3, 2), range=round(l["range"] * 1.15, 1)) for l in ROOMS["lights"]]
    for id, x, z, y, e, r in (("hall_1", -4.4, -4.5, 2.1, 1.1, 6), ("hall_2", -0.7, -4.5, 2.1, 1.1, 6), ("hall_3", 3.0, -4.5, 2.1, 1.1, 6), ("hall_4", -3.6, 0.8, 2.1, .9, 6), ("hall_chess", 5.6, -1.6, 2.6, 1.0, 5), ("hall_lamp", 4.3, .75, 1.7, .8, 4.5),
                              ("tower_light", -7.2, -14.1, 1.7, 1.2, 6), ("tower_way", -6.2, -7.5, 2.9, .9, 5.5), ("listening_fill", 1.5, -10.5, 2.9, 1.0, 8), ("salon_fill", 0, 9.4, 5.6, 2.4, 12), ("salon_piano_fill", -3, 11.3, 2.7, 1.0, 5.5),
                              ("library_fill", 14.5, 12.5, 2.9, .8, 6), ("model_fill", 15.6, -2.4, 3.1, .9, 6)):
        lights.append(Lt(id, *at(x, z), y, (.3, .3), e, r, AMBER, panel=False))
    # Green daylight through the windows.
    for i, (x, z, r) in enumerate([(1.5, -14.2, 5), (11, -14.2, 4.5), (17, -14.2, 4.5), (19.2, -10, 4.5), (19.2, 4.5, 4.5), (19.2, 10.5, 4.5), (14, 14.2, 5), (-4, 14.2, 7), (4, 14.2, 7)]):
        lights.append(Lt(f"window_light_{i + 1}", *at(x, z), 2.0 if r < 6 else 3.2, (.3, .3), .8, r, "#bfe8c4", panel=False))
    return rooms, walls, props, lights


def build():
    stone = dict(rock="moby_rock", meters=4.0, depth=1.3)
    masonry = dict(rock="cathedral_ashlar", meters=3.2, depth=1.0, tint="#b4c6c2", bright=1.1, shine=.05)
    ground = look(-10, [
        {"model": "b10_wood", "rock": "museum_bark", "tint": "#b9cdf0", "meters": 2.4, "depth": 1.4, "bright": 1.3, "shine": .02, "second": "odd_forest", "second_tint": "#4a5058", "second_meters": 2.6, "second_depth": .2},
        {"model": "b10_cliff", **stone, "tint": "#b6c4c4", "bright": 1.05, "shine": .12},
        {"model": "b10_gate", **stone, "tint": "#c6d2d4", "bright": 1.6, "shine": .15},
        {"model": "b10_shore", **stone, "tint": "#b4c4bf", "bright": 1.0, "shine": .3},
        {"model": "b10_land", **stone, "tint": "#c3d2c4", "bright": 2.1, "second": "suburb_turf", "second_tint": "#8579a2", "second_meters": 2.8, "second_depth": .3},
        {"model": "b10_walls", **masonry}, {"model": "b10_outer", **masonry}, {"model": "b10_inner", **{**masonry, "bright": .62}}, {"model": "b10_keep", **{**masonry, "bright": .52}}],
        above=("#7d8f8c", .11), below=("#39423f", .13), air="#0a0d0c", glow=.55,
        key_a={"at": [5, 27, 33], "reach": 62, "color": "#d3dfdb", "energy": 12}, key_b={"at": [33, 8.5, 67], "reach": 92, "color": "#c6e0ca", "energy": 13},
        fog={"color": "#5d6f69", "density": .02, "energy": .55},
        far={"above": ["#a9d2ae", .24], "below": ["#3f5a43", .14], "key_a": {"at": [-46, 46, 112], "reach": 210, "color": "#dcf3d6", "energy": 5.0},
             "key_b": {"at": [0, 10, 186], "reach": 72, "color": "#c2ecc2", "energy": 6.5}, "fog": {"color": "#94ad95", "density": .012, "energy": .5}},
        river={"color": "#5f7a6a", "density": .013, "shut": .04, "energy": .26, "pale": "#c4e2bd"}) # On the water, and under the mouth of the hollow.
    rooms, walls, house_props, lights = house()

    props = [ground, P("scene", "b10_scene", 0, 0), P("act", "b10_ferry", 0, 0), P("guide", "b10_lamp", .9, 11.2, 188, 0), gate(-10, 1, (0, PLACES["on"]), 180, stone="#4a5146"),
             P("canto_1", "finale_canto", -2.5, 5.0, 80, -.02, part="inferno", canto=1), P("canto_2", "finale_canto", -3.2, 20.5, 80, -.6, part="inferno", canto=2),
             P("canto_3", "finale_canto", 3.7, 55.0, 268, -3.05, part="inferno", canto=3, key_a=0.0, ink="#ffffff", stone="#8c8f8a"), P("canto_4", "finale_canto", 3.0, 180.5, 205, -.03, part="inferno", canto=4, stone="#a9afa4"),
             P("poets", "b10_circle", -6.2, 196.5, 0, .02),
             P("master", "b10_figure", -11.2, 206.0, 70, .02, figure="b10_master", seat=.42), P("listener_1", "b10_figure", -9.0, 207.6, -120, .02, figure="b10_listener"),
             P("listener_2", "b10_figure", -8.8, 204.9, -75, .02, figure="b10_poet_b"), P("alone", "b10_figure", 4.6, 184.6, 205, .02, figure="b10_alone"),
             P("walker_1", "b10_figure", -4.6, 224.5, 160, .02, figure="b10_poet_a"), P("walker_2", "b10_figure", -3.7, 225.6, -120, .02, figure="b10_poet_b")]
    kinds = {k: {"script": f"res://game/props/finale/inferno/{k}.gd", "boxes": []} for k in ("b10_scene", "b10_ferry", "b10_lamp", "b10_circle", "b10_figure")}
    e = lambda y: y + 1.67
    looks(-10, ("door", (0, 1.2), 180, 1), ("wood", (-.6, 8.0), 180, 6), ("path", (-1.6, 19), 200, 5), ("gate", (.8, 29), 180, 13, e(-1.6)), ("words", (0, 34.5), 180, 24, e(-1.9)), ("through", (0, 47), 180, -3, e(-2)),
          ("shore", (0, 53), 180, -4, e(-2.7)), ("jetty", (0, 61.4), 195, -8, e(-3.4)), ("back", (1.5, 64.5), 20, 9, e(-3.4)), ("neutrals", (-6, 57.5), 75, 3, e(-3.2)),
          ("river", (2.7, 76), 180, 2, e(-3.9)), ("mouth", (2.7, 86), 180, 4, e(-3.9)), ("first", (0, 47.5), 180, 0, e(-2)), ("behind", (2.7, 80), 10, 4, e(-3.9)), ("far", (2.7, 102), 180, 4, e(-3.9)), ("beach", (0, 124), 180, 5, e(-3.4)), ("walls", (0, 131), 180, 7, e(-2.8)), ("gates", (0, 138.4), 180, 6, e(-2.7)),
          ("between", (.4, 155), 180, 4, e(-1.4)), ("lawn", (0, 177), 180, 2), ("poets", (-6.2, 192), 180, -2), ("keep", (0, 190), 215, 6), ("door_house", (4.5, 209), 270, 2), ("from_south", (9, 233), 330, 6),
          ("stone_1", (.2, 4.4), 105, -8), ("stone_2", (-.6, 19.0), 120, -8, e(-.5)), ("stone_3", (1.6, 53.6), 238, -8, e(-2.7)), ("stone_4", (1.6, 177), 205, -4), ("on", (0, 228), 180, 3), ("look_back", (0, 214), 0, 4),
          ("hall", at(-7, -1.85), 270, 0), ("tower", at(-6.2, -6), 0, -3), ("listening", at(-3.8, -10), 262, -4), ("study", at(8.6, -10), 270, -4), ("model", at(12.8, -.7), 300, -8), ("library", at(9.2, 3), 235, -2), ("library_window", at(14, 6), 235, 0),
          ("salon", at(-6.6, 3), 215, 4), ("piano", at(0, 7.4), 130, -5), ("salon_window", at(2, 8), 180, 8))
    import os
    bare = "BARE" in os.environ
    level(-10, 3.6, [] if bare else rooms, elevator_core("cathedral_ashlar") + ([] if bare else walls), props + ([] if bare else house_props), [] if bare else lights, kinds=kinds, baseboard="pent_brass", walls_hide=True)


