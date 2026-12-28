"""The garage's still props, for basement_garage.py: columns, beams, ramps and furniture."""
from basement_kit import *
from made_things import carton, fixed, stored

CONC, DECK = "basement_concrete", "garage_deck"
YEL, RED, STEEL = "#c79a28 r0.6", "#8f1c12 r0.5", "steel"
G = "basement/garage/"


def script(name, *boxes, **k): return prop(list(boxes), script=G + name, **k)


def wheel_old(r, x, y, z):
    """A carriage wheel standing in the YZ plane."""
    ring = [[0, r * math.sin(a), r * math.cos(a)] for a in [math.tau * i / 28 for i in range(29)]]
    out = [tube([[0, r + p[1], p[2]] for p in ring], .024, "#4a2f1c r0.8", x, y, z, 6), cyl(.13, .2, x, y + r - .1, z, "#2a1a10 r0.7", turn=[0, 0, 90])]
    for i in range(12):
        a = math.tau * i / 12
        out.append(tube([[0, r + r * .1 * math.sin(a), r * .1 * math.cos(a)], [0, r + r * .97 * math.sin(a), r * .97 * math.cos(a)]], .013, "#4a2f1c r0.8", x, y, z, 5))
    return out


def build(ramp):
    x0, x1, top, foot = ramp
    run = top - foot
    long, lean = math.hypot(run, 4), math.degrees(math.atan2(4, run))
    a = math.radians(lean)
    street = math.hypot(11, 1.65); tilt = math.degrees(math.atan2(1.65, 11)); st = math.radians(tilt)
    P_ = {
        "garage_column": prop([s(.56, 3.75, .56, 0, 0, 0, CONC)], merge=False),
        "garage_beam": prop([b(8.4, .5, .42, 0, 0, 0, CONC)]),
        "garage_joist": prop([b(.3, .32, 8.4, 0, 0, 0, CONC)]),
        # The main ramp. It climbs toward +Z.
        "garage_ramp": prop([{**s(x1 - x0 - .2, .25, long + .08, 0, 2.0 - .125 / math.cos(a) - .125, 0, DECK), "turn": [-lean, 0, 0]}]),
        "garage_street_ramp": prop([{**s(street + .08, .25, 7.4, 0, .825 - .125 / math.cos(st) - .125, 0, DECK), "turn": [0, 0, tilt]}, s(2.0, 1.65, 7.4, 6.5, 0, 0, DECK)]),
        "garage_curb": prop([s(8.6, .13, 1.8, 0, 0, 0, CONC, r=.03), b(8.62, .06, 1.82, 0, .06, 0, YEL, r=.02)]),
        "garage_bollard": prop([cyl(.17, .95, 0, 0, 0, YEL), sph(.17, .1, .17, 0, .9, 0, YEL), cyl(.175, .08, 0, .62, 0, "#1b1b1b r0.8"), cyl(.175, .08, 0, .4, 0, "#1b1b1b r0.8"), hit(.17, .98, .17, 0, 0, 0)], merge=True),
        "garage_stop": prop([s(1.8, .13, .17, 0, 0, 0, CONC, r=.03), b(.3, .132, .175, -.6, 0, 0, YEL, r=.02), b(.3, .132, .175, .6, 0, 0, YEL, r=.02)], merge=True),
        "garage_pipes": prop([b(8.4, .1, .1, 0, .3, 0, "#8f1c12 r0.55", r=.049), b(8.4, .05, .05, 0, .33, .22, "#8b8d86 r0.6 m0.4", r=.024), b(8.4, .05, .05, 0, .33, .3, "#8b8d86 r0.6 m0.4", r=.024)]
                              + [q for x in (-2.8, 0, 2.8) for q in (cyl(.03, .12, x, .4, 0, "#8f1c12 r0.55"), cyl(.05, .015, x, .2, 0, "brass"), cyl(.018, .1, x, .21, 0, "brass"))]
                              + [b(.03, .5, .03, x, .38, .1, "steel") for x in (-4.1, 1.4)], merge=True),
        "garage_drainpipe": prop([cyl(.12, 3.75, 0, 0, .09, "#4b4f4b r0.7 m0.3"), cyl(.15, .1, 0, 1.2, .09, "#4b4f4b r0.7 m0.3"), cyl(.15, .1, 0, 2.6, .09, "#4b4f4b r0.7 m0.3"), b(.24, .04, .06, 0, 1.9, .03, "steel")], merge=True),
        "garage_duct": prop([b(8.4, .5, .8, 0, 0, 0, "#7d817c r0.45 m0.5")] + [b(.04, .54, .84, x, -.02, 0, "#6a6e6a r0.5 m0.5") for x in (-4.1, -2.1, 0, 2.1)], merge=True),
        "garage_puddle": prop([b(2.6, .002, 2.0, 0, .0085, 0, "garage_puddle")]),
        "garage_mirror": prop([tube([[0, 0, 0], [0, .1, .22]], .018, STEEL), {**sph(.72, .72, .2, 0, -.22, .2, "#aebcc2 r0.12 m0.55"), "turn": [24, 0, 0]}, {**lathe([[.37, 0], [.385, .03], [.355, .05]], 0, .11, .25, "#c65a1c r0.5"), "turn": [114, 0, 0]}], merge=False),
        "garage_marks": script("marks"),
        "garage_car": script("car"),
        "garage_turntable": script("turntable"),
        "garage_bell_hose": script("bell_hose"),
        "garage_lap_board": script("lap_board"),
        "garage_barrier": script("barrier"),
        "garage_ticket_machine": script("ticket_machine"),
        "garage_pay_station": script("pay_station"),
        "garage_key_board": script("key_board"),
        "garage_shutter": script("shutter"),
        "garage_wash": script("wash"),
        "garage_lift": script("lift"),
        "garage_creeper": script("creeper"),
        "garage_air": script("air"),
        "garage_chest": script("chest"),
        "garage_monitors": script("monitors"),
        "garage_valet": script("valet"),
        "garage_soda": script("soda"),
        "garage_cones": script("cones"),
        "garage_cone_sign": script("cone_sign"),
        "garage_drain": script("drain"),
        "garage_fan": script("fan"),
        "garage_tube_lamp": script("tube_lamp"),
        "garage_cover": script("cover"),
        "garage_little_radio": script("little_radio"),
        "garage_extinguisher": script("extinguisher"),
        "garage_sign": script("sign"),
        "garage_keep_clear": script("keep_clear"),
        "garage_covered_car": prop([hit(1.72, 1.35, 4.3, 0, 0, 0)], models=[{"scene": "res://art/models/covered_car/covered_car.gltf", "at": [0, 0, 0]}]),
        "garage_old_tire": prop(models=[{"scene": "res://art/models/old_tyre/old_tyre.gltf", "at": [0, .08, 0], "turn": [90, 0, 0]}], boxes=[hit(.6, .16, .6, 0, 0, 0)]),
        "garage_tire_stack": prop(models=[{"scene": "res://art/models/old_tyre/old_tyre.gltf", "at": [(-1) ** i * .02, .08 + .16 * i, .02 * (i % 3)], "turn": [90, 40 * i, 0]} for i in range(5)], boxes=[hit(.6, .8, .6, 0, 0, 0)]),
        "garage_barrel": prop(models=[model("Barrel_01")], boxes=[hit(.56, .87, .56, 0, 0, 0)]),
        "garage_trash_can": prop(models=[model("metal_trash_can", -.48, only=["metal_trash_can", "metal_trash_can_handle_left", "metal_trash_can_handle_right"])], boxes=[hit(.6, .8, .6, 0, 0, 0)], script="basement/garage/trash_can"),
        "garage_utility": prop(models=[model("utility_box_01")], boxes=[hit(.52, 1.12, .43, 0, 0, 0)]),
        "garage_welder": prop(models=[model("portable_welding_cart")], boxes=[hit(.8, 1.4, .6, 0, 0, -.05)]),
        "garage_tool_cart": prop(models=[model("tool_cart")], boxes=[hit(1.25, .96, .72, 0, 0, 0)]),
        "garage_jerrycan": prop(models=[model("metal_jerrycan")], boxes=[hit(.34, .46, .16, 0, 0, 0)]),
        "garage_tool_chest": prop(models=[model("metal_tool_chest")], boxes=[hit(.68, .5, .3, 0, 0, 0)]),
        # The booth: glass from the waist up, open at the west end.
        "garage_booth": prop([
            s(3.3, 1.0, .08, 0, 0, -.81, "#b3482a r0.6"), s(3.3, 1.0, .08, 0, 0, .81, "#b3482a r0.6"), s(.08, 1.0, 1.7, 1.61, 0, 0, "#b3482a r0.6"),
            b(3.32, .16, .1, 0, .72, -.82, "#e0a53a r0.6"), b(3.32, .16, .1, 0, .72, .82, "#e0a53a r0.6"), b(.1, .16, 1.72, 1.62, .72, 0, "#e0a53a r0.6"),
            s(3.3, 1.3, .02, 0, 1.0, -.81, "glass"), s(3.3, 1.3, .02, 0, 1.0, .81, "glass"),
            s(.05, 2.5, 1.62, 1.6, 0, 0, "none"), b(.06, .4, 1.62, 1.6, 2.1, 0, "#b3482a r0.6"),
            *[b(.07, 1.35, .07, x, .98, z, "#7d3b1c r0.6") for x in (-1.6, 0, 1.6) for z in (-.81, .81)],
            b(3.6, .1, 2.0, 0, 2.3, 0, "#7d3b1c r0.6"), b(3.64, .14, 2.04, 0, 2.33, 0, "#b3482a r0.6"), b(3.3, .02, 1.7, 0, 2.28, 0, "#d8c9a8 r0.8"),
            s(.45, .05, 1.5, 1.33, .92, 0, "#6b4322 r0.5"), b(.04, .9, 1.4, 1.5, 0, 0, "#6b4322 r0.6"),
            b(3.2, .02, 1.6, 0, .0, 0, "#3a2f28 r0.9"), hit(.06, 2.3, .5, -1.62, 0, -.58),
        ], merge=False),
        "garage_stool": prop([lathe([[.165, 0], [.182, .014], [.182, .05], [.165, .072], [.1, .086], [0, .09]], 0, .645, 0, "#7a1f18 r0.5"), lathe([[.17, 0], [.188, .006], [.188, .022], [.17, .028]], 0, .636, 0, "chrome"), cyl(.05, .64, 0, 0, 0, STEEL), lathe([[.2, 0], [.19, .018], [.11, .03], [.05, .055], [.028, .09]], 0, 0, 0, STEEL), lathe([[.17, .0], [.185, .012], [.17, .024]], 0, .25, 0, "chrome")]
            + [tube([[0, 0, 0], [.17 * math.cos(a), 0, .17 * math.sin(a)]], .008, "chrome", 0, .262, 0, 6) for a in (0, math.tau / 3, 2 * math.tau / 3)] + [hit(.34, .7, .34, 0, 0, 0)], merge=True, seats=[{"at": [0, .72, 0], "size": [.45, .8, .45]}]),
        "garage_phone": prop(models=[thing("telephone")], merge=True),
        "garage_raffle": prop([b(1.1, .84, .02, 0, 1.0, 0, "#efe3c4 r0.8"), b(.05, 1.9, .05, -.6, 0, 0, STEEL), b(.05, 1.9, .05, .6, 0, 0, STEEL), b(1.3, .04, .5, 0, 0, 0, STEEL), hit(1.25, 1.9, .2, 0, 0, 0)], node={"scene": "res://game/props/basement/garage/raffle.tscn", "at": [0, 1.42, .015]}, merge=True),
        "garage_rates": prop([b(1.14, 1.06, .03, 0, -.03, .015, "#6b4322 r0.6")], node={"scene": "res://game/props/basement/garage/rates.tscn", "at": [0, .5, .034]}),
        "garage_poster_tires": prop([b(.68, .96, .015, 0, 0, .008, "metal_dark")], node={"scene": "res://game/props/basement/garage/poster_tires.tscn", "at": [0, .48, .018]}),
        "garage_poster_van": prop([b(.68, .96, .015, 0, 0, .008, "metal_dark")], node={"scene": "res://game/props/basement/garage/poster_van.tscn", "at": [0, .48, .018]}),
        "garage_calendar": prop([b(.3, .01, .01, 0, .42, .006, "metal")], node={"scene": "res://game/props/basement/garage/calendar.tscn", "at": [0, .21, .008]}),
        # The coffer over the prize car, with a ring of light.
        "garage_coffer": prop([b(16.8, 1.85, .12, 0, 0, z, "#7d3b1c r0.8") for z in (-5.44, 5.44)] + [b(.12, 1.85, 11, x, 0, 0, "#7d3b1c r0.8") for x in (-8.34, 8.34)]
                              + [lathe([[r, 0], [r + .16, 0], [r + .16, .12], [r, .12]], 0, .55 + .25 * i, 0, m, 40) for i, (r, m) in enumerate(((3.9, "#e0a53a r0.6"), (3.3, "#d8782a r0.6"), (2.7, "#b3482a r0.6")))]
                              + [lathe([[3.72, 0], [3.86, 0]], 0, .56, 0, "#ffe2ae r0.5 g2.2", 40)]
                              + [b(.03, 1.3, .03, x * 3.95, .6, z * 3.95, "steel") for x, z in ((.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7))], merge=True),
        "garage_bench": prop([s(2.0, .06, .42, 0, .42, 0, "none"), s(2.0, .34, .08, 0, .56, -.22, "none"), *fixed("padded_bench", 0, 0, 0)], merge=True,
                             seats=[{"at": [x, .48, .02], "size": [.62, .9, .5]} for x in (-.66, 0, .66)]),
        "garage_locker": prop([s(1.2, 1.96, .5, 0, 0, 0, "#5a7a78 r0.5 m0.2")] + [q for i in range(4) for q in (b(.285, 1.82, .02, -.45 + .3 * i, .1, .25, "#66898a r0.45 m0.2"), b(.16, .012, .01, -.45 + .3 * i, 1.7, .262, "#22302f r0.8"), b(.16, .012, .01, -.45 + .3 * i, 1.66, .262, "#22302f r0.8"), b(.02, .08, .02, -.35 + .3 * i, 1.05, .266, "chrome"))], merge=True),
        "garage_table": prop([s(1.5, .04, .8, 0, .72, 0, "#d8c9a8 r0.4", r=.015), b(1.52, .035, .82, 0, .7, 0, "chrome", r=.015), b(.7, .03, .3, 0, .67, 0, STEEL)]
            + [q for x in (-.42, .42) for q in (cyl(.07, .64, x, .03, 0, "chrome"), lathe([[.11, 0], [.075, .025], [.036, .07]], x, .03, 0, STEEL), lathe([[.036, 0], [.065, .03], [.1, .045]], x, .63, 0, STEEL),
                                                b(.09, .035, .56, x, 0, 0, STEEL, r=.012))], merge=True),
        "garage_desk": prop([s(1.8, .05, .8, 0, .74, 0, "none"), hit(1.8, .74, .7, 0, 0, 0), *fixed("steel_desk", 0, 0, 0)], merge=True),
        "garage_workbench": prop([s(3.0, .08, .8, 0, .82, 0, "none"), hit(3, .82, .7, 0, 0, 0), *fixed("workbench", 0, 0, 0, scale=[1.25, .978, 1.0]),
                                  *fixed("toolboard", 0, 1.02, -.425, scale=[1.25, .85, 1.0]), b(.3, .03, .16, 1.32, 2.05, -.34, "#6b4322 r0.6"), *stored("tool_box_green", .42, .22, .2, .15, .901, -.12, 6), *carton(.3, .16, .22, .6, .901, -.08, -8, seed=2)],
                                 [thing("can_ochre", .95, .9, -.2, 20, .75), thing("can_red", 1.07, .9, -.25, -15, .75), thing("can_iron", 1.2, .9, -.17, 40, .62)], merge=True),
        "garage_stand": prop([cyl(.05, .42, 0, 0, 0, "#8f1c12 r0.5"), b(.12, .03, .06, 0, .42, 0, STEEL)] + [{**b(.03, .34, .03, x, 0, z, "#8f1c12 r0.5"), "turn": [-24 * (1 if z > 0 else -1), 0, 24 * (1 if x > 0 else -1)]} for x in (-.08, .08) for z in (-.08, .08)], merge=True),
        "garage_battery_charger": prop([hit(.42, .66, .32, 0, 0, 0), *fixed("charger", 0, 0, 0)], merge=True),
        "garage_crate": prop([s(.6, .4, .4, 0, 0, 0, "none"), *stored("crate_pine", .62, .4, .42, 0, 0, 0)], merge=True),
        "garage_boxes": prop([s(.6, .45, .5, 0, 0, 0, "none"), {**s(.5, .4, .45, .08, .45, 0, "none"), "turn": [0, 14, 0]}, s(.55, .5, .5, -.68, 0, .05, "none"), *carton(.6, .45, .5, 0, 0, 0, seed=0), *carton(.5, .4, .45, .08, .451, 0, 14, seed=3), *carton(.55, .5, .5, -.68, 0, .05, seed=1)], merge=True),
        "garage_blanket": prop(models=[thing("blanket_olive", scale=.95), thing("blanket_rust", -.1, .09, 0, 12, .55)], merge=True),
        "garage_floor_lamp": prop([lathe([[.16, 0], [.155, .018], [.11, .026], [.09, .05], [.03, .07], [.015, .1]], 0, 0, 0, "metal_dark"), cyl(.028, 1.4, 0, .08, 0, "brass"),
            lathe([[.014, 0], [.032, .025], [.014, .05]], 0, .45, 0, "brass"), lathe([[.014, 0], [.028, .02], [.014, .04]], 0, 1.2, 0, "brass"),
            lathe([[.21, 0], [.19, .05], [.155, .15], [.13, .26]], 0, 1.32, 0, "#f0b060 r0.7 g1.2"), lathe([[.214, 0], [.212, .022]], 0, 1.32, 0, "#8f4a1c r0.7"), lathe([[.134, 0], [.132, .018]], 0, 1.562, 0, "#8f4a1c r0.7"),
            cyl(.012, .13, 0, 1.48, 0, "brass"), lathe([[.006, 0], [.018, .015], [.004, .035]], 0, 1.605, 0, "brass"), cyl(.003, .17, .08, 1.18, .05, "brass"), lathe([[.002, 0], [.011, .012], [.003, .024]], .08, 1.155, .05, "brass")], merge=True),
        "garage_hubcaps": prop([{**lathe([[0, .05], [.03 + .01 * (i % 3), .045], [.07, .02], [.13 + .005 * (i % 4), .035], [.165 + .01 * (i % 2), .0]], x, y, .01, ["chrome", "steel", "#c9c4b4 r0.35 m0.6"][i % 3], 18), "turn": [90, 0, 0]} for i, (x, y) in enumerate([(-.9 + .45 * a, .45 * c) for c in range(3) for a in range(5)]) if i != 7], merge=True),
        # Sign panels for the reserved bay.
        "garage_reserved": prop([b(.5, .34, .015, 0, 0, .01, "#efe9d8 r0.5"), b(.52, .36, .01, 0, -.01, .005, "metal_dark")], node={"scene": "res://game/props/basement/garage/reserved.tscn", "at": [0, .17, .02]}),
        "garage_street_cable": prop([b(.12, .8, .06, 0, 0, 0, "#c79a28 r0.6", r=.02), b(.135, .035, .072, 0, .01, 0, "metal_dark", r=.012), b(.135, .035, .072, 0, .755, 0, "metal_dark", r=.012),
            lathe([[.032, 0], [.02, .04], [.014, .07]], 0, .8, 0, "plastic_black"), tube([[0, 0, 0], [0, .16, 0], [.03, .3, -.015]], .009, "plastic_black", 0, .86, 0, 8),
            cyl(.072, .016, 0, .55, .03, "metal_dark", turn=[90, 0, 0]), cyl(.072, .016, 0, .3, .03, "metal_dark", turn=[90, 0, 0]),
            cyl(.05, .04, 0, .55, .04, "#1f7a3a r0.4", turn=[90, 0, 0]), cyl(.05, .04, 0, .3, .04, "#8f1c12 r0.4", turn=[90, 0, 0]),
            b(.06, .03, .004, 0, .63, .031, "#e9e4d4 r0.6"), b(.06, .03, .004, 0, .19, .031, "#e9e4d4 r0.6")] + [cyl(.008, .006, x, y, .03, "chrome", turn=[90, 0, 0]) for x in (-.04, .04) for y in (.08, .71)], merge=True),
        # What was here before: a stable.
        "garage_stall": prop([s(.12, 1.6, 2.6, 0, 0, 0, "#4a3524 r0.9"), b(.16, .1, 2.66, 0, 1.58, 0, "#33241a r0.8", r=.03), cyl(.18, 2.0, 0, 0, 1.35, "#33241a r0.85"), sph(.22, .2, .22, 0, 1.95, 1.35, "basement_rust")], merge=True),
        "garage_trough": prop([hit(1.7, .5, .6, 0, 0, 0), b(1.62, .1, .52, 0, .08, 0, "stone_dark", r=.02)] + [b(.22, .08, .56, x, 0, 0, "stone_dark", r=.015) for x in (-.6, .6)]
            + [b(1.66, .34, .08, 0, .14, z, "stone_dark", r=.025) for z in (-.26, .26)] + [b(.08, .34, .44, x, .14, 0, "stone_dark", r=.025) for x in (-.79, .79)]
            + [b(1.72, .06, .11, 0, .46, z, "stone_dark", r=.025) for z in (-.26, .26)] + [b(.11, .06, .42, x, .46, 0, "stone_dark", r=.025) for x in (-.805, .805)]
            + [b(1.52, .02, .44, 0, .42, 0, "garage_puddle")], merge=False),
        "garage_ring": prop([cyl(.12, .02, 0, 0, .01, "basement_rust", turn=[90, 0, 0]), tube([[.09 * math.sin(math.tau * i / 16), .03 + .09 * math.cos(math.tau * i / 16) - .09, .04] for i in range(17)], .011, "basement_rust")], merge=True),
        "garage_arch": prop([prism([[-1.5, 0]] + [[1.5 * -math.cos(math.pi * i / 14), 1.6 + 1.1 * math.sin(math.pi * i / 14)] for i in range(15)] + [[1.5, 0]], .1, 0, 0, .03, "greenhouse_brick"),
                             *[{**b(.24, .34, .16, 1.62 * -math.cos(math.pi * i / 12), 1.6 + 1.22 * math.sin(math.pi * i / 12) - .17, .06, "stone", r=.02), "turn": [0, 0, 90 - 180 * i / 12]} for i in range(13)],
                             b(.24, 1.6, .16, -1.62, 0, .06, "stone", r=.02), b(.24, 1.6, .16, 1.62, 0, .06, "stone", r=.02)], merge=True),
        "garage_carriage": prop([*wheel_old(.62, .78, 0, -.75), *wheel_old(.62, -.78, 0, -.75), *wheel_old(.45, .72, 0, .95), *wheel_old(.45, -.72, 0, .95),
                                 tube([[-.78, .62, -.75], [.78, .62, -.75]], .03, "basement_rust"), tube([[-.72, .45, .95], [.72, .45, .95]], .03, "basement_rust"),
                                 s(1.25, .1, 2.1, 0, .78, 0, "#1d1512 r0.5"), b(.06, .62, 1.1, -.62, .85, -.45, "#1d1512 r0.4", r=.02), b(.06, .62, 1.1, .62, .85, -.45, "#1d1512 r0.4", r=.02), b(1.25, 1.0, .07, 0, .85, -1.0, "#1d1512 r0.4", r=.02),
                                 b(1.12, .14, .5, 0, 1.12, -.68, "#5c1a1c r0.8", r=.05), b(1.12, .5, .12, 0, 1.24, -.92, "#5c1a1c r0.8", r=.05), b(1.12, .3, .45, 0, .86, -.68, "#1d1512 r0.6"),
                                 tube([[-.62, 1.46, -.95], [-.62, 2.05, -.8], [-.62, 2.15, -.4], [-.62, 1.95, .1]], .018, "#1d1512 r0.4"), tube([[.62, 1.46, -.95], [.62, 2.05, -.8], [.62, 2.15, -.4], [.62, 1.95, .1]], .018, "#1d1512 r0.4"),
                                 {**b(1.28, .03, 1.1, 0, 2.05, -.42, "#14100e r0.9"), "turn": [-8, 0, 0]}, {**b(1.28, .7, .03, 0, 1.45, -.98, "#14100e r0.9"), "turn": [8, 0, 0]},
                                 b(1.1, .1, .36, 0, 1.2, .62, "#2a1c14 r0.6", r=.03), b(1.1, .35, .3, 0, .86, .62, "#1d1512 r0.5"), {**b(1.2, .5, .04, 0, .86, 1.12, "#1d1512 r0.5"), "turn": [14, 0, 0]},
                                 tube([[-.4, .55, 1.0], [-.42, .5, 2.2], [-.4, .3, 3.2]], .025, "#4a2f1c r0.8"), tube([[.4, .55, 1.0], [.42, .5, 2.2], [.4, .3, 3.2]], .025, "#4a2f1c r0.8"),
                                 sph(.16, .22, .12, -.72, 1.3, .55, "brass"), sph(.16, .22, .12, .72, 1.3, .55, "brass"), hit(1.7, .85, 2.7, 0, 0, 0), hit(1.3, 1.2, .2, 0, .85, -1)],
                                merge=True, seats=[{"at": [-.28, 1.26, -.62], "size": [.55, 1.6, .7]}, {"at": [.28, 1.26, -.62], "size": [.55, 1.6, .7]}]),
        "garage_straw": prop([hit(1, .45, .5, 0, 0, 0)], [thing("straw_bale", scale=1.09)], merge=True, seats=[{"at": [0, .47, .02], "size": [1, .6, .5]}]),
        "garage_chair": prop([b(.44, .05, .42, 0, .43, 0, "#d8782a r0.5", r=.02), b(.42, .36, .04, 0, .52, -.21, "#d8782a r0.5", r=.02), tube([[-.2, 0, .2], [-.2, .44, .18], [-.2, .44, -.18], [-.2, .9, -.24]], .012, "chrome"), tube([[.2, 0, .2], [.2, .44, .18], [.2, .44, -.18], [.2, .9, -.24]], .012, "chrome"), tube([[-.2, 0, -.24], [-.2, .43, -.16]], .012, "chrome"), tube([[.2, 0, -.24], [.2, .43, -.16]], .012, "chrome"), hit(.4, .46, .4, 0, 0, 0)], merge=True, seats=[{"at": [0, .48, 0], "size": [.5, .95, .5]}]),
        "garage_bike": prop([hit(.3, .95, 1.6, 0, 0, 0)], [model("roadster_bicycle")], merge=True),
    }
    # Added after the light was baked, so they are lit by probes.
    for name in ("course", "loose", "tire_alley"): P_["garage_" + name] = script(name) | {"moves": True}
    return P_


