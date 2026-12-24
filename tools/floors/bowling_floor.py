#!/usr/bin/env python3
"""Lays out the Eleventh Frame on levels 8 and 9: the rooms, what stands in them and the lights.

  tools/floors/bowling_floor.py && scripts/generate

The props themselves come from the other bowling_*.py files here. A few that only
make sense in this layout, such as the hall's ceiling lights, are below.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from floor_kit import *
from bowling_bar import bar_set

TEAL, CREAM, WALNUT = "#2a5a5c r0.75", "#d8c9a8 r0.8", "bowling_walnut"
OXBLOOD, DARK = "#47191a r0.7", "#241f1c r0.9"
AMBER, PEACH = "#ffb469", "#ffd2a0"
FOUL = 7.8 # Where the foul line lies on the plan.
LANES = [9.625 + 1.75 * i for i in range(6)]
PAIRS = [10.5, 14.0, 17.5]
KINDS = ["open", "open", "bumpers", "ivy", "practice", "closed"]


def starburst(size):
    """Brass rods from a hub, against a wall."""
    parts = [cyl(size * 0.16, 0.05, 0, size / 2 - 0.025, 0.05, "#d4622a r0.4", turn=[90, 0, 0])]
    for i in range(16):
        a, r = math.tau * i / 16, size / 2 * (1.0 if i % 4 == 0 else 0.62 if i % 2 == 0 else 0.8)
        x, y = math.sin(a), math.cos(a)
        parts.append(tube([[x * size * 0.07, size / 2 + y * size * 0.07, 0.05], [x * r, size / 2 + y * r, 0.05]], 0.009, "#b08a3c r0.28 m1", sides=6))
        parts.append(sph(0.05, 0.05, 0.05, x * r, size / 2 + y * r - 0.025, 0.05, "#efe2c6 r0.5" if i % 2 else "#1d6b6e r0.4", sides=10))
    return prop(parts, merge=True)


wprops("bowling_floor", {
    # A ceiling trough across the hall, glowing along both lower edges.
    "bowling_cove": prop([b(11.6, 0.28, 0.9, 0, 0.07, 0, CREAM), b(11.6, 0.05, 0.62, 0, 0.0, 0, WALNUT),
                          b(11.5, 0.03, 0.05, 0, 0.035, 0.36, "#ff9a50 r0.5 g1.6"), b(11.5, 0.03, 0.05, 0, 0.035, -0.36, "#ff9a50 r0.5 g1.6")], merge=True),
    # Covers the strip between the outer lanes and the walls, which the sunken floor would leave open.
    "bowling_lane_edge": prop([s(0.65, 0.18, 20.8, 0, 0, 0, WALNUT), b(0.02, 0.012, 20.8, -0.3, 0.18, 0, "#b08a3c r0.28 m1")]),
    "bowling_burst": starburst(1.5),
    "bowling_burst_small": starburst(0.9),
    "bowling_piano": prop(scene="res://game/music/upright_piano.tscn"),
})
kit = json.loads((R / "data/props/bowling_floor.json").read_text())
del kit["props"]["bowling_piano"]["boxes"]
(R / "data/props/bowling_floor.json").write_text(json.dumps(kit, indent=1) + "\n")


def upstairs(*items):
    """Names on the upper storey start with up_, so nothing shares a name."""
    return on(1, *[{**item, "id": "up_" + item["id"]} for item in items])


def tall(*walls, height=4.0):
    """Walls beside the hall reach the next storey or the hall's ceiling, and down past the sunken lanes."""
    return [{**w, "height": height, "bottom": -0.2} for w in walls]


GLASS = (2.6, 0.4, 0.45, 2.25)
rooms = [
    room("concourse", [-8, 1.3, 8, 15], "bowling_carpet", CREAM, 3.7),
    {**room("lanes", [8, -13.15, 20, 15], "bowling_walnut", "#22383a r0.9", 7.4), "slope": {"axis": "z", "from": FOUL - 0.02, "to": FOUL - 0.12, "drop": 0.16}},
    room("billiards", [-20, -5, -8, 15], "bowling_carpet", DARK),
    room("league_room", [-14.5, -15, -2, -5], "terrazzo", CREAM),
    room("owners_office", [-20, -15, -14.5, -5], "carpet", CREAM),
    room("workshop", [-2, -15, 8, -5], "tile", "ceiling"),
    room("machine_aisle", [8, -15, 20, -13.15], "tile", DARK),
] + upstairs(
    room("foyer", [-8, 1.3, 8, 15], "bowling_lounge_carpet", DARK),
    room("bar", [-20, -5, -8, 15], "bowling_lounge_carpet", DARK),
    room("ballroom", [-20, -15, -2, -5], "bowling_lounge_carpet", DARK),
    room("card_room", [-2, -15, 8, -5], "bowling_lounge_carpet", CREAM),
)
low_core, high_core = core(TEAL), core(OXBLOOD)
walls = [
    wall("facade_north", [-20, -15], [20, -15], "metal_dark", windows=GLASS, thickness=0.3),
    wall("facade_west", [-20, -15], [-20, 15], TEAL, thickness=0.3),
    *tall(wall("facade_south", [-20, 15], [20, 15], "metal_dark", windows=GLASS, thickness=0.3)),
    *low_core[:2], low_core[3],
    *tall(wall("facade_east", [20, -15], [20, 15], TEAL, thickness=0.3), low_core[2],
          wall("hall_north", [8, -15], [8, -5], TEAL, [door("aisle_door", 0.95)]), height=7.4),
    *tall(wall("hall_front", [8, 1.3], [8, 15], TEAL, [gap("way", 10.2, 5.6, 3.0)])),
    {**wall("mask", [8, FOUL - 17.9], [20, FOUL - 17.9], "#22383a r0.9", [gap("pins", 6, 10.5, 2.2)], height=7.4), "bottom": -0.2},
    wall("mask_back", [8, -13.15], [20, -13.15], DARK, [gap("machines", 6, 11.6, 2.6)], height=7.4),
    wall("billiards_front", [-8, 1.3], [-8, 15], WALNUT, [gap("way", 2.4, 3.2, 2.7), gap("back_way", 12.3, 1.8, 2.7)]),
    wall("north_wall", [-20, -5], [-8, -5], WALNUT, [gap("league_way", 9.3, 2.4, 2.5)]),
    wall("office_wall", [-14.5, -15], [-14.5, -5], CREAM, [door("office_door", 7.5)]),
    wall("workshop_wall", [-2, -15], [-2, -5], CREAM, [door("workshop_door", 4)]),
    wall("shoe_back", [-2.6, 13.1], [5.4, 13.1], WALNUT, height=3.7),
] + upstairs(
    wall("facade_north", [-20, -15], [8, -15], "metal_dark", windows=GLASS, thickness=0.3),
    wall("facade_south", [-20, 15], [20, 15], "metal_dark", windows=GLASS, thickness=0.3),
    wall("facade_west", [-20, -15], [-20, 15], WALNUT, thickness=0.3),
    *high_core[:2], high_core[3],
    wall("bar_front", [-8, 1.3], [-8, 15], WALNUT, [gap("way", 2.35, 3.3, 2.7), gap("back_way", 12.3, 1.8, 2.7)]),
    wall("ballroom_front", [-20, -5], [-8, -5], WALNUT, [gap("way", 6.5, 8, 2.9)]),
    wall("card_wall", [-2, -15], [-2, -5], WALNUT, [gap("way", 5, 1.8, 2.4)]),
)

props = [
    # Concourse
    P("shoe_counter", "bowling_shoe_counter", 0.9, 10.3, 180),
    P("shoe_wall", "bowling_shoe_wall", 0.9, 12.76, 180),
    P("sign", "bowling_neon_sign", 0.9, 12.98, 180, 2.32),
    P("light_panel", "bowling_light_panel", -0.6, 10.5, 0, 1.05),
    P("rate_board", "bowling_rate_board", 4.35, 12.9, 180, 1.3),
    P("ball_racks", "bowling_ball_rack", 7.6, 3.2, -90, rep=(1, 2, 0, 1.7)),
    P("popcorn", "bowling_popcorn", 4.6, 1.75),
    P("scale", "bowling_penny_scale", 6.4, 1.85),
    P("poster_while", "bowling_poster_while", -2.6, 1.42, 0, 1.15),
    P("poster_cosmic", "bowling_poster_cosmic", -3.7, 1.42, 0, 1.15),
    P("speaker_concourse", "bowling_pa_speaker", -5.4, 1.42, 0, 2.9),
    P("waiting_sofas", "bowling_sofa_curved", -3.2, 4.0),
    P("waiting_sofa_back", "bowling_sofa_curved", -3.2, 7.4, 180),
    P("waiting_table", "bowling_coffee_table_boomerang", -3.2, 5.7),
    P("waiting_magazine", "magazine_vantage", -3.4, 5.7, 14, 0.415),
    P("plant_counter", "tall_plant", -3.3, 12.7),
    P("concourse_seats", "bowling_club_chair", -1.4, 14.1, 180, rep=(3, 1, 2.3, 0)),
    P("concourse_table", "bowling_cocktail_table", -0.25, 14.1, rep=(2, 1, 2.3, 0)),
    P("poster_league", "bowling_poster_league", -7.88, 13.0 - 1.9 + 3.35, 90, 1.15),
    # Lanes
    *[{**P(f"lane_{i + 1}", "bowling_lane", x, FOUL), "set": {"number": i + 1, "kind": KINDS[i]}} for i, x in enumerate(LANES)],
    *[P(f"telescore_{i + 1}", "bowling_telescore", x, FOUL - 2.8, y=0.16, number=i + 1) for i, x in enumerate(LANES)],
    *[P(f"ball_return_{i + 1}", "bowling_ball_return", x, FOUL + 3.25, haunted=i == 2) for i, x in enumerate(PAIRS)],
    P("settees", "bowling_settee", PAIRS[0], 13.45, rep=(3, 1, 3.5, 0)),
    P("lane_edge_west", "bowling_lane_edge", 8.42, -2.7),
    P("lane_edge_east", "bowling_lane_edge", 19.55, -2.7, 180),
    P("mirror_ball", "bowling_mirror_ball", 14, 1.8, y=0.16),
    P("coves", "bowling_cove", 14, 11.5, y=7.05, rep=(1, 2, 0, -4)),
    P("coves_low", "bowling_cove", 14, 3.5, y=7.21, rep=(1, 4, 0, -4)),
    P("speaker_lanes", "bowling_pa_speaker", 19.84, 9.8, -90, 3.0),
    *[P(f"burst_{i + 1}", "bowling_burst" if i % 2 == 0 else "bowling_burst_small", 19.84, z, -90, y)
      for i, (z, y) in enumerate([(6, 3.4), (3.6, 4.6), (0.8, 3.1), (-1.9, 4.5), (-4.4, 3.2), (-7, 4.4)])],
    P("wrench", "bowling_wrench", LANES[5] - 0.5, -13.7, 40),
    # Billiards
    P("pool_racked", "bowling_pool_table", -13.8, 0.4, starts="racked"),
    P("pool_left", "bowling_pool_table", -13.8, 5.4, starts="left"),
    P("pool_lamps", "bowling_pool_lamp", -13.8, 0.4, rep=(1, 2, 0, 5)),
    P("score_beads", "bowling_score_beads", -13.8, 2.9),
    P("shuffleboard", "bowling_shuffleboard", -19.3, 2.2, 90),
    P("darts", "bowling_darts", -16.6, -4.88),
    P("cue_rack", "bowling_cue_rack", -8.12, -2.2, -90),
    P("pool_rules", "bowling_house_rules", -13.2, -4.88),
    P("spectators_east", "bowling_spectator_chairs", -8.75, 7.4, -90),
    P("spectators_south", "bowling_spectator_chairs", -15.5, 8.4, 180, rep=(2, 1, 3.4, 0)),
    P("billiard_tables", "bowling_cocktail_table", -16.6, 12.2, rep=(2, 1, 4.2, 0)),
    P("billiard_chairs_west", "bowling_club_chair", -17.5, 12.2, 90, rep=(2, 1, 4.2, 0)),
    P("billiard_chairs_east", "bowling_club_chair", -15.7, 12.2, -90, rep=(2, 1, 4.2, 0)),
    P("poster_lounge", "bowling_poster_lounge", -19.84, 7.4, 90, 1.15),
    P("speaker_billiards", "bowling_pa_speaker", -19.84, 11, 90, 2.8),
    # League room
    P("lockers", "bowling_lockers", -12.6, -5.35, 180),
    P("trophy_case", "bowling_trophy_case", -5.4, -5.35, 180),
    P("standings", "bowling_standings", -9.6, -14.82, 0, 0.9),
    P("league_table", "bowling_coffee_table_boomerang", -8.2, -10),
    P("league_sofa", "bowling_sofa_curved", -8.2, -11.6),
    P("league_chairs", "bowling_club_chair", -9.3, -8.5, 180, rep=(2, 1, 2.2, 0)),
    P("league_booths", "bowling_booth", -13.5, -13.6, 90, rep=(1, 2, 0, 2.3)),
    P("league_rounds", "round_table", -4.4, -13.2, rep=(1, 2, 0, 3.0)),
    P("league_round_west", "chair", -5.3, -13.2, -90, rep=(1, 2, 0, 3.0)),
    P("league_round_east", "chair", -3.5, -13.2, 90, rep=(1, 2, 0, 3.0)),
    P("league_plant", "tall_plant", -2.7, -5.8),
    P("league_racks", "bowling_ball_rack", -14.1, -8.7 + 3.0, 90),
    P("league_bench", "bench", -12.4, -8.2),
    P("speaker_league", "bowling_pa_speaker", -2.12, -9, -90, 2.8),
    # Office
    P("desk", "bowling_office_desk", -17.3, -10.6),
    P("desk_chair", "office_chair", -17.3, -11.6, 180),
    P("safe", "bowling_office_safe", -19.45, -6.2, 90),
    P("office_guest", "bowling_club_chair", -17.0, -8.7, 180),
    P("office_rules", "bowling_office_rules", -17.5, -5.12, 180, 1.3),
    P("office_shelf", "bookcase", -14.8, -12.6, -90),
    P("office_cabinets", "cabinet", -16.2, -14.5, rep=(2, 1, 0.95, 0)),
    P("office_poster", "bowling_poster_while", -19.84, -8.6, 90, 1.2),
    P("office_credenza", "credenza", -19.5, -11.2, 90),
    P("office_plant", "tall_plant", -19.2, -14.2),
    # Workshop
    P("drill", "bowling_drill_press", 1.2, -5.55, 180),
    P("pin_bench", "bowling_pin_bench", 4.6, -5.5, 180),
    P("tools", "bowling_tool_board", 7.86, -7.6, -90, 0.95),
    P("time_clock", "bowling_time_clock", -1.88, -8.2, 90),
    P("pin_shelves", "bowling_pin_shelves", -1.65, -13.2, 90),
    P("pin_shelves_two", "bowling_pin_shelves", 0.6, -14.5),
    P("work_cabinets", "cabinet", 2.6, -14.5, rep=(2, 1, 0.95, 0)),
    P("work_balls", "bowling_ball_rack", 5.9, -14.55),
    P("work_bin", "waste_bin", 6.2, -5.5),
    P("work_shelf", "shelf", -0.8, -5.45, 180),
    P("parts", "bowling_parts_shelves", 7.6, -10.6, -90),
    P("assembly_table", "workbench", 2.8, -10.4),
    P("workshop_stool", "bowling_bar_stool", 2.8, -11.3),
]

FELT = {"Pin Pals": "#d4622a", "Third Shift": "#1d6b6e", "Late Elevator": "#5c1a1c", "Gutter Balls": "#4a4a2c", "Eleventh Frame": "#23211f"}


def pennant(name, team, x, z, yaw, y, says):
    return P("pennant_" + name, "bowling_pennant", x, z, yaw, y, scale=1.25, team=team, felt=FELT[team], says=says)


# On the walls of level 8
props += [
    P("neon_billiards", "bowling_neon_billiards", -7.88, 3.7, 90, 2.88),
    P("neon_cocktails", "bowling_neon_cocktails", -7.88, 13.6, 90, 2.84, sign_id="cocktails", size=[1.7, 0.72], light="#ff8a4c"),
    P("stair_1962", "bowling_photo_night_1962", -7.88, 11.3, 90, 1.75),
    P("stair_1969", "bowling_photo_night_1969", -7.88, 10.1, 90, 2.45),
    P("stair_1976", "bowling_photo_night_1976", -7.88, 8.95, 90, 3.14),
    P("poster_pell", "bowling_poster_pell", 2.5, 1.42, 0, 1.15),
    P("poster_perfect", "bowling_poster_perfect", -6.7, 1.42, 0, 1.15),
    P("poster_dance", "bowling_poster_dance", 7.88, 7.4, -90, 1.15),
    pennant("house", "Eleventh Frame", 7.88, 3.2, -90, 1.95, "Sold at the counter, a dollar ten. They ordered eleven."),
    pennant("shift", "Third Shift", 7.88, 5.0, -90, 1.95, "Third Shift. We came from work."),
    *[P(f"banner_{year}", "bowling_banner", 8.12, z, 90, 2.6, scale=1.45, year=year, team=team, felt=felt) for year, team, felt, z in (
        ("1963", "Third Shift", "#1d6b6e", 0.3), ("1965", "Pin Pals", "#5c1a1c", -1.75), ("1968", "Third Shift", "#1d6b6e", -3.8), ("1971", "Pin Pals", "#5c1a1c", -6.1), ("1979", "", "#23211f", -8.15))],
    P("poster_eight", "bowling_poster_eight", -8.12, 0.4, -90, 1.15),
    pennant("pals", "Pin Pals", -8.12, 6.3, -90, 1.9, "Pin Pals. First place, and they never stop saying so."),
    pennant("balls", "Gutter Balls", -8.12, 8.5, -90, 1.9, "The Gutter Balls. Somebody hung it upside down first."),
    P("poster_highball", "bowling_poster_highball", -8.12, 11.3, -90, 1.15),
    P("burst_billiards", "bowling_burst_small", -19.84, 9.2, 90, 1.5),
    # League room
    P("shirt_pals", "bowling_shirt_pin_pals", -8.7, -5.12, 180, 1.25),
    P("shirt_elevator", "bowling_shirt_late_elevator", -7.4, -5.12, 180, 1.25),
    P("signed_pins", "bowling_signed_pins", -2.12, -7.4, -90, 1.2),
    pennant("league_pals", "Pin Pals", -14.38, -13.6, 90, 1.8, "Pin Pals, 1971. The tip has been mended."),
    pennant("league_elevator", "Late Elevator", -14.38, -11.3, 90, 1.8, "Late Elevator. Always one short."),
    pennant("league_shift", "Third Shift", -2.12, -13.2, -90, 1.8, "Third Shift, 1968. Machine oil on one corner."),
    P("office_perfect", "bowling_poster_perfect", -14.62, -9.6, -90, 1.2),
]


def upper(*items):
    return on(1, *items)


BOOTHS = [(-9.0, -2.6, -90), (-9.0, 8.4, -90)]
up = [
    # Foyer and balcony
    P("coat_check", "bowling_coat_check", 5.2, 2.1),
    P("neon_lounge", "bowling_neon_lounge", -7.88, 9.0, 90, 1.7),
    *[P(f"balcony_{i + 1}", "bowling_balcony_counter", 7.55, z, -90) for i, z in enumerate((4.9, 8.3, 11.7))],
    P("dividers", "bowling_divider", -2.6, 5.4, 90, rep=(1, 2, 0, 2.4)),
    P("foyer_sofas", "bowling_sofa_curved", 1.9, 13.6, 180),
    P("foyer_table", "bowling_coffee_table_boomerang", 1.9, 12.0),
    P("foyer_chairs", "bowling_club_chair", 0.8, 10.4, rep=(2, 1, 1.9, 0)),
    P("overlook_tables", "bowling_cocktail_table", 4.6, 6.6, rep=(1, 2, 0, 3.6)),
    P("overlook_lamps", "bowling_table_lamp", 4.6, 6.6, 0, 0.555, rep=(1, 2, 0, 3.6)),
    P("overlook_chairs", "bowling_club_chair", 4.6, 5.65, rep=(1, 2, 0, 3.6)),
    P("overlook_chairs_two", "bowling_club_chair", 4.6, 7.55, 180, rep=(1, 2, 0, 3.6)),
    P("foyer_plant", "tall_plant", -4.3, 14.2),
    P("foyer_sputnik", "bowling_sputnik_lamp", 1.9, 7.6, 0, 3.4),
    P("foyer_lamp", "bowling_table_lamp", 1.75, 12.0, 0, 0.41),
    P("poster_up", "bowling_poster_lounge", -2.6, 1.42, 0, 1.15),
    P("sconces_core", "bowling_cone_sconce", -1.8, 1.42, 0, 1.75, rep=(2, 1, 3.6, 0)),
    # Bar
    *bar_set(-17.75, 3.0, 90),
    P("pendants", "bowling_pendant_row", -17.6, 3.0, 90, 3.4),
    *[P(f"booth_{i + 1}", "bowling_booth", x, z, yaw) for i, (x, z, yaw) in enumerate(BOOTHS)],
    P("window_booths", "bowling_booth", -17.6, 13.9, 180, rep=(3, 1, 3.0, 0)),
    P("window_lamps", "bowling_table_lamp", -17.45, 13.66, 0, 0.745, rep=(3, 1, 3.0, 0)),
    P("window_boxes", "bowling_wall_box", -17.75, 13.85, 0, 0.745, rep=(3, 1, 3.0, 0)),
    *[P(f"booth_lamp_{i + 1}", "bowling_table_lamp", x - 0.24, z + 0.15, 0, 0.745) for i, (x, z, _) in enumerate(BOOTHS)],
    P("bar_tables", "bowling_cocktail_table", -12.3, 1.2, rep=(1, 3, 0, 3.4)),
    P("bar_table_lamps", "bowling_table_lamp", -12.3, 1.2, 0, 0.555, rep=(1, 3, 0, 3.4)),
    P("bar_chairs_north", "bowling_club_chair", -12.3, 0.25, rep=(1, 3, 0, 3.4)),
    P("bar_chairs_south", "bowling_club_chair", -12.3, 2.15, 180, rep=(1, 3, 0, 3.4)),
    P("bar_sputniks", "bowling_sputnik_lamp", -12.3, 2.9, 0, 3.4, rep=(1, 2, 0, 6.8), drop=0.7),
    P("bar_switch", "bowling_light_switch", -8.12, 5.6, -90, 1.2),
    # Ballroom
    P("stage", "bowling_stage", -16.6, -13.55),
    P("microphone", "bowling_microphone", -16.6, -12.9, 0, 0.18),
    P("drums", "bowling_drums", -17.0, -13.9, 0, 0.18),
    P("dance_floor", "bowling_dance_floor", -14.2, -9.0),
    P("jukebox", "bowling_jukebox", -10.6, -14.45),
    P("piano", "bowling_piano", -6.6, -14.4),
    P("ballroom_tables", "bowling_cocktail_table", -9.6, -10.6, rep=(2, 2, 3.4, 3.2)),
    P("ballroom_lamps", "bowling_table_lamp", -9.6, -10.6, 0, 0.555, rep=(2, 2, 3.4, 3.2)),
    P("ballroom_chairs_west", "bowling_club_chair", -10.5, -10.6, 90, rep=(2, 2, 3.4, 3.2)),
    P("ballroom_chairs_east", "bowling_club_chair", -8.7, -10.6, -90, rep=(2, 2, 3.4, 3.2)),
    P("ballroom_sputnik", "bowling_sputnik_lamp", -14.2, -9.0, 0, 3.4, size=0.8),
    P("sconces_ballroom", "bowling_cone_sconce", -19.84, -10.5, 90, 1.75, rep=(1, 2, 0, 3.5)),
    # Card room
    P("card_sofa", "bowling_sofa_curved", 3, -13.4),
    P("card_table", "bowling_coffee_table_boomerang", 3, -11.8),
    P("card_chairs", "bowling_club_chair", 1.6, -10.2, 180, rep=(2, 1, 2.8, 0)),
    P("card_games", "round_table", 3, -7.3),
    P("card_seats", "bowling_club_chair", 1.95, -7.3, 90),
    P("card_seat_east", "bowling_club_chair", 4.05, -7.3, -90),
    P("card_shelves", "bookcase", 7.7, -11.5, -90, rep=(1, 2, 0, 1.3)),
    P("card_credenza", "credenza", 7.6, -7.4, -90),
    P("card_magazine", "magazine_idle_hour", 2.7, -11.8, 12, 0.415),
    P("card_magazine_two", "magazine_slow_supper", 3.25, -11.75, -20, 0.415),
    P("card_plant", "tall_plant", -1.2, -14.1),
    P("card_lamp", "bowling_sputnik_lamp", 3, -9.6, 0, 3.4),
    P("card_ashtray", "bowling_ashtray", 3.1, -7.2, 0, 0.74),
    # On the walls of level 9
    P("stair_1983", "bowling_photo_night_1983", -7.88, 7.0, 90, 0.75),
    P("neon_dancing", "bowling_neon_dancing", -13.5, -4.88, 0, 2.94, sign_id="dancing", size=[1.7, 0.42], light="#ffb469"),
    P("foyer_kites", "bowling_art_kites", -4.9, 1.42, 0, 1.4),
    P("bar_moons", "bowling_art_moons", -8.12, 8.4, -90, 1.6),
    P("bar_kites", "bowling_art_kites", -8.12, -2.6, -90, 1.6),
    P("bar_highball", "bowling_poster_highball", -8.12, 11.2, -90, 1.2),
    P("bar_perfect", "bowling_poster_perfect", -8.7, -4.88, 0, 1.2),
    P("ballroom_burst", "bowling_burst", -19.84, -8.75, 90, 1.2),
    P("ballroom_dance", "bowling_poster_dance", -2.12, -7.3, -90, 1.2),
    P("ballroom_moons", "bowling_art_moons", -2.12, -12.7, -90, 1.5),
    P("ballroom_skyline", "bowling_art_skyline", -5.1, -5.12, 180, 1.4),
    P("ballroom_burst_west", "bowling_burst_small", -6.6, -5.12, 180, 1.25),
    P("ballroom_burst_east", "bowling_burst_small", -3.6, -5.12, 180, 1.25),
    P("card_skyline", "bowling_art_skyline", 3, -5.12, 180, 1.45),
    P("card_burst_west", "bowling_burst_small", 1.5, -5.12, 180, 1.3),
    P("card_burst_east", "bowling_burst_small", 4.5, -5.12, 180, 1.3),
    P("card_kites", "bowling_art_kites", -1.88, -7.3, 90, 1.45),
    P("card_pell", "bowling_poster_pell", -1.88, -12.6, 90, 1.2),
]
props += upstairs(*up)

lights = [
    Lt("concourse_lights", -3.4, 4.6, 3.68, (0.9, 0.12), 1.25, 8, PEACH, rep=(2, 2, 6.6, 3.6)),
    Lt("counter_lights", -0.6, 11.6, 3.68, (0.8, 0.12), 0.9, 4.5, AMBER, rep=(2, 1, 3, 0)),
    Lt("concourse_back", 1, 14.1, 3.68, (0.8, 0.12), 0.7, 5, AMBER),
    Lt("foot_of_stairs", -6.4, 13, 3.68, (0.8, 0.12), 0.8, 5, PEACH),
    Lt("approach_lights", 11, 11.5, 7.0, (1, 1), 2.6, 9.5, PEACH, panel=False, rep=(2, 1, 6, 0)),
    Lt("hall_lights", 14, 7.5, 7.0, (1, 1), 1.7, 9, AMBER, panel=False, rep=(1, 4, 0, -4.3)),
    Lt("pool_room", -16.8, 10.8, 3.38, (0.8, 0.12), 0.9, 6.5, AMBER, rep=(2, 1, 5.4, 0)),
    Lt("pool_north", -16.6, -2.6, 3.38, (0.9, 0.12), 0.9, 5.5, PEACH, rep=(2, 1, 5.6, 0)),
    Lt("pool_middle", -18.4, 3, 3.38, (0.12, 0.8), 0.6, 5, AMBER),
    Lt("league_lights", -11.6, -10, 3.38, (1.2, 0.12), 1.2, 7, PEACH, rep=(2, 1, 6, 0)),
    Lt("office_light", -17.3, -9.8, 3.38, (0.9, 0.12), 0.9, 6, PEACH),
    Lt("workshop_lights", 1, -10, 3.38, (1.2, 0.3), 1.2, 7, None, rep=(2, 1, 4.4, 0)),
    Lt("aisle_lights", 10.5, -14.1, 3.38, (0.9, 0.12), 0.9, 5, None, rep=(3, 1, 3.6, 0)),
] + upstairs(
    Lt("foyer_lights", -1.4, 3.4, 3.38, (0.7, 0.1), 0.7, 6, AMBER, rep=(2, 1, 5, 0)),
    Lt("foyer_window", 1.9, 12.4, 3.38, (0.7, 0.1), 0.7, 6, AMBER),
    Lt("stair_light", -6.5, 9, 3.38, (0.1, 0.7), 0.8, 6, AMBER),
    Lt("bar_lights", -16.2, 1.4, 3.38, (0.7, 0.1), 0.8, 6, AMBER, rep=(1, 2, 0, 3.6)),
    Lt("bar_room", -11.8, 2.6, 3.38, (0.7, 0.1), 0.55, 6.5, AMBER, rep=(1, 2, 0, 7)),
    Lt("bar_corner", -16.5, 12.0, 3.38, (0.7, 0.1), 0.5, 6, AMBER),
    Lt("ballroom_lights", -14.4, -9, 3.38, (0.7, 0.1), 0.8, 7, "#ff9a5c", rep=(2, 1, 8, 0)),
    Lt("card_lights", 3, -10, 3.38, (0.9, 0.1), 0.9, 7.5, AMBER),
)

wfloor("bowling", 3.4, rooms, walls, props, lights, "bowling_walnut")
path = R / "data/floors/bowling.json"
data = json.loads(path.read_text())
data["wells"] = [well("stairwell", [-7.7, 5.8, -5.3, 12.1], 0, 1, WALNUT)]
data["stairs"] = [stairs("lounge_stairs", -6.5, 12.0, 0, 2.0, 4.0, 6.2, WALNUT, runner="bowling_lounge_carpet", rail="#b08a3c r0.28 m1")]
data["rails"] = [
    rail("up_well_east", [-5.25, 5.8], [-5.25, 12.15], "#b08a3c r0.28 m1", storey=1),
    rail("up_well_south", [-7.8, 12.15], [-5.25, 12.15], "#b08a3c r0.28 m1", storey=1),
    rail("up_balcony", [7.95, 1.4], [7.95, 14.85], "#b08a3c r0.28 m1", storey=1, panel="glass"),
]
lines = ["{"]
for i, (key, value) in enumerate(data.items()): # One item on each line, as in the other floors.
    comma = "," if i < len(data) - 1 else ""
    if isinstance(value, list):
        lines += [f'  "{key}": ['] + ["    " + json.dumps(item) + ("," if j < len(value) - 1 else "") for j, item in enumerate(value)] + ["  ]" + comma]
    else:
        lines.append(f'  "{key}": {json.dumps(value)}{comma}')
path.write_text("\n".join(lines + ["}"]) + "\n")

building = R / "data/building.json"
stop(8, "The Eleventh Frame", "bowling")
stop(9, "The Lounge", "bowling")
text = building.read_text()
if '"floor": "bowling", "storey": 1' not in text:
    building.write_text(text.replace('"name": "The Lounge", "floor": "bowling"', '"name": "The Lounge", "floor": "bowling", "storey": 1'))


def view(name, level, x, z, yaw, pitch=-5, y=1.67, **more):
    return {"name": "bowling_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


views([
    view("concourse", 8, 0, 2.2, 180), view("lanes", 8, 9, 13.2, -22, 2), view("lanes_from_line", 8, 14.9, 9.2, 4, 0),
    view("settees", 8, 8.9, 8.6, 230, -8), view("stairs", 8, -2.6, 13, 62, 6), view("billiards", 8, -9.2, 9.8, 48, -8),
    view("darts", 8, -13.6, -0.9, 45, -4), view("league", 8, -3, -13.8, 128, -6), view("office", 8, -15.2, -5.8, 42, -12),
    view("workshop", 8, -1.2, -6, -42, -10), view("machines", 8, 8.8, -14.2, -82, -6),
    view("balcony", 9, 6.6, 3.0, -128, -16), view("foyer", 9, 0, 2.2, 180), view("over_lanes", 9, 7.6, 6.6, -52, -22),
    view("bar", 9, -10.4, 6.8, 62, -6), view("bar_close", 9, -14.9, 1.6, 100, -8), view("ballroom", 9, -9.6, -5.6, 38, -8),
    view("card_room", 9, -1.2, -6, -40, -10), view("card_wall", 9, 6.2, -13.2, 150, -4),
    view("stair_wall", 8, -4.2, 12.6, 75, 12), view("banners", 8, 18.6, 6.5, 55, 12), view("league_wall", 8, -11.2, -12.6, -128, -2), view("ballroom_wall", 9, -10, -13.6, -138, -4),
    view("billiards_wall", 8, -14.5, 11.2, -62, 0), view("concourse_wall", 8, 3.2, 12.2, 32, 4), view("lanes_door", 8, -2.5, 6, -92, 4),
    view("booths", 9, -10.4, 9.8, 128, -12),
], "bowling_")
