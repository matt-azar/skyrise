"""The control room and the observatory, and the dish, the solar array and the floodlights outside.

`net` must stay the first prop, because the others ask it for the state of things. What stands still is
sculpted by tools/moon/models/control_room.py and control_observatory.py, the working parts are put on by
game/props/moon/control_*.gd, and the boxes here are only what the player bumps into.

The control room from north to south: the plot on the wall and the way past it to the works and the
observatory, the consoles that face it, and on a step behind them the radio desk with the teletype. West
of these are the log, the chart table and the coffee, east the computer and a corner with the television,
where three of the crew's chairs stand as they were left. In the observatory the study is by the door, the
telescope in the middle, and plates and the darkroom at the far end.
"""
from moon_kit import *

STEP = .14 # How high the radio desk stands
CONSOLES = (12, 1.95) # The middle one
HALF, FRONT = .754, .475 # Of a console: half its width, and the corner its neighbor turns about
TURN = 14


def M(file, *only, at=(0, 0, 0), turn=None): return {"scene": f"res://art/models/moon_control/{file}.glb", "at": list(at), **({"only": list(only)} if only else {}), **({"turn": turn} if turn else {})}
def made(file, *boxes, only=(), **k): return prop([hit(*q) for q in boxes], models=[M(file, *only)], **k)


def console(name): return made("consoles", (1.5, .74, .86, 0, 0, .02), (1.5, .36, .29, 0, .74, -.285), (1.5, .24, .22, 0, 1.10, -.32), only=[name], script=f"moon/control_{name}")
def end(name): return made("consoles", (.53, .74, .86, 0, 0, .02), (.53, .36, .29, 0, .74, -.285), (.53, .24, .22, 0, 1.10, -.32), only=[name])
def rack(name): return made("racks", (.56, 2.0, .58, 0, 0, 0), only=[name])


def step(w, d):
    """The step the radio desk stands on, carpeted, with an aluminum edge. Unseen slopes let the player up."""
    k = .24
    lean, long, y = math.degrees(math.atan2(STEP, k)), math.hypot(STEP, k), STEP / 2 - .024
    side = lambda x: b(long, .03, d, x * (w / 2 + k / 2), y, 0, "none", turn=[0, 0, -x * lean], solid=True)
    return prop([b(w, STEP - .012, d, 0, 0, 0, SAGE_DARK, solid=True), b(w - .06, .012, d - .04, 0, STEP - .012, .02, "moon_carpet"),
                 b(w, .035, .035, 0, STEP - .035, -d / 2 + .0175, ALUMINUM, .008), *[b(.035, .035, d - .035, x * (w / 2 - .0175), STEP - .035, .0175, ALUMINUM, .008) for x in (-1, 1)],
                 *[b(w - .1, .006, .01, 0, .03 + i * .03, -d / 2 - .002, CHARCOAL) for i in range(2)],
                 b(w, .03, long, 0, y, -d / 2 - k / 2, "none", turn=[-lean, 0, 0], solid=True), side(-1), side(1)])


PROPS = {
    "moon_control_net": prop([], script="moon/control_net"),
    "moon_control_chair": made("chair", (.46, .48, .44, 0, 0, 0), only=["base"], script="moon/control_chair", seats=[{"at": [0, .505, 0], "yaw": 0, "size": [.6, 1.05, .58]}]),
    "moon_control_outside": console("outside"), "moon_control_radar": console("radar"), "moon_control_antenna": console("antenna"),
    "moon_control_wedge": made("consoles", (.10, 1.32, .5, 0, 0, -.17), only=["wedge"]), "moon_control_end_west": end("end_west"), "moon_control_end_east": end("end_east"),
    "moon_control_plot": made("plot", script="moon/control_plot"), "moon_control_clocks": made("clocks", script="moon/control_clocks"), "moon_control_tray": made("tray"),
    "moon_control_step": step(4.8, 2.4),
    "moon_control_radio": made("radio", (2.1, .74, .72, 0, 0, 0), (.96, .48, .34, -.02, .74, -.01), (.62, .48, .33, .76, .74, -.015), script="moon/control_radio"),
    "moon_control_shelf": made("shelf", (1.37, .66, .27, 0, -.01, 0)), "moon_control_teletype": made("teletype", (.52, 1.0, .46, 0, 0, -.01), (.5, .1, .2, 0, .68, .3), script="moon/control_teletype"),
    "moon_control_rack_receivers": rack("receivers"), "moon_control_rack_telemetry": rack("telemetry"), "moon_control_rack_transmitter": rack("transmitter"),
    "moon_control_television": made("television", (.88, 1.38, .62, 0, 0, -.05), script="moon/control_television"), "moon_control_tea_table": made("tea_table", (.56, .46, .56, 0, 0, 0)), "moon_control_divider": made("divider", (1.95, 1.2, .33, 0, 0, 0)),
    "moon_control_computer": made("computer", (1.94, 2.02, .66, 0, 0, 0), (.32, .24, .34, -.72, 2.0, 0), script="moon/control_computer"), "moon_control_printer": made("printer", (1.12, 1.03, .56, 0, 0, 0)),
    "moon_control_table": made("table", (1.7, .90, 1.02, 0, 0, 0)), "moon_control_counter": made("counter", (3.0, .82, .44, 0, 0, 0)), "moon_control_board": made("board", script="moon/control_board"),
    # The observatory
    "moon_control_telescope": prop([lathe([(1.90, .0015), (1.94, .0015), (1.94, .003), (1.90, .003), (1.90, .0015)], 0, 0, 0, ORANGE, 64), hit(.62, .3, .62, 0, 0, 0), hit(.46, 1.5, .46, 0, 0, 0)], models=[M("telescope", "pier")], script="moon/control_telescope"),
    "moon_control_observer": made("observer", (.44, .62, .72, 0, 0, 0), (.44, .7, .2, 0, .62, -.12), seats=[{"at": [0, .665, .24], "yaw": 0, "size": [.5, 1.0, .6]}]), "moon_control_ladder": made("ladder", (.55, .84, .92, 0, 0, 0), (.55, .8, .1, 0, .84, -.40)),
    "moon_control_easel": made("lectern", (.72, 1.0, .56, 0, 0, 0)), "moon_control_dome_desk": made("dome_desk", (1.6, .86, .42, 0, 0, 0)),
    "moon_control_bench": made("bench", (2.3, .9, .66, 0, 0, 0), script="moon/control_bench"), "moon_control_enlarger": made("enlarger", (1.05, .84, .6, 0, 0, 0), (.3, .9, .4, -.16, .84, -.04)), "moon_control_curtain": made("curtain", only=["rail"], script="moon/control_curtain"),
    "moon_control_study": made("study", (1.55, .74, .7, 0, 0, 0)), "moon_control_stool": made("stool", (.36, .64, .36, 0, 0, 0), seats=[{"at": [0, .655, 0], "yaw": 0, "size": [.5, .9, .5]}]),
    "moon_control_globe": prop([lathe([(0, 0), (.1, 0), (.104, .004), (.1, .016), (.034, .026), (.022, .04), (.018, .06), (.028, .068), (.022, .075), (0, .075)], 0, 0, 0, WALNUT, 40), hit(.2, .3, .2, 0, 0, 0)], script="moon/control_globe"),
    "moon_control_cabinet": made("plate_cabinet", (.98, 1.34, .5, 0, 0, 0)), "moon_control_light_table": made("light_table", (1.62, .82, .62, 0, 0, 0)), "moon_control_optics": made("optics", (1.9, .88, .6, 0, 0, 0)), "moon_control_bookcase": made("bookcase", (2.1, .98, .3, 0, 0, 0)), "moon_control_charts": made("charts", (.98, .87, .66, 0, 0, 0)),
    "moon_control_picture": prop([], script="moon/control_picture"),
    # Outside
    "moon_control_dish": made("dish", (1.5, .5, 1.5, 0, -.3, 0), (.7, 2.6, .7, 0, .1, 0), only=["foot"], script="moon/control_dish"),
    "moon_control_array": made("array", *[(.16, 1.6, .9, x, 0, 0) for x in (-5.72, -.44, .44, 5.72)], (.42, 1.3, .34, 0, 0, .2), only=["posts"], script="moon/control_array"),
    "moon_control_flood": made("flood", (.3, 3.4, .3, 0, 0, 0), only=["pole"], script="moon/control_flood"),
}


def turned(x, z, yaw):
    """Where a place in a prop is when the prop is turned."""
    a = math.radians(yaw)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


def row():
    """The consoles in an arc, each turned toward the middle, with the gaps between them filled."""
    out = [P("control_console_radar", "moon_control_radar", *CONSOLES)]
    chairs = {"ed": (*[a + c for a, c in zip(CONSOLES, turned(.06, .88, 0))], 176)}
    for side, names in ((-1, ("outside", "end_west", "lionel")), (1, ("antenna", "end_east", "theo"))):
        corner = [CONSOLES[0] + side * HALF, CONSOLES[1] + FRONT]
        for i, half in enumerate((HALF, .267)):
            yaw = -side * TURN * (i + 1)
            fill = turned(0, FRONT, yaw + side * TURN / 2)
            out.append(P(f"control_wedge_{names[0]}_{i + 1}", "moon_control_wedge", corner[0] - fill[0], corner[1] - fill[1], yaw + side * TURN / 2))
            to = turned(-side * half, FRONT, yaw)
            at = (corner[0] - to[0], corner[1] - to[1])
            out.append(P(f"control_console_{names[i]}" if i == 0 else f"control_{names[i]}", f"moon_control_{names[i]}", *at, yaw))
            if i == 0:
                back = turned(.05, .90, yaw)
                chairs[names[2]] = (at[0] + back[0], at[1] + back[1], 180 + yaw + side * 9)
            far = turned(side * half, FRONT, yaw)
            corner = [at[0] + far[0], at[1] + far[1]]
    return out, chairs


def place():
    picture = lambda id, file, label, w, h, x, y, z, yaw: P(f"control_{id}", "moon_control_picture", x, z, yaw, y=y, picture=file, label=label, width=w, height=h)
    paper = lambda id, text, x, y, z, yaw=0, lying=False: P(id, "document", x, z, yaw, y=y, text="moon_control/" + text, **({} if lying else {"standing": True}))
    seat = lambda id, name, x, z, yaw, y=None: P(f"control_chair_{id}", "moon_control_chair", x, z, yaw, y=y, owner_name=name)
    consoles, chairs = row()
    rack = lambda id, kind, x, z, yaw, y=None: P(f"control_rack_{id}", f"moon_control_rack_{kind}", x, z, yaw, y=y)
    return {
        "walls": [wall("control_darkroom_south", [15.86, -8.12], [18, -8.12], WALL, thickness=.08), wall("control_darkroom_west", [15.9, -8.12], [15.9, -11], WALL, [gap("control_darkroom_way", .95, 1.0, 2.1)], thickness=.08)],
        "props": [
            P("control_net", "moon_control_net", 12, 3, y=0),
            # The room looks north, at the plot.
            P("control_plot", "moon_control_plot", 12, -.9, y=1.25), P("control_clocks", "moon_control_clocks", 12, -.3, y=2.48), P("control_tray", "moon_control_tray", 12, 1.72, y=H),
            *consoles, seat("lionel", "BRANDYWINE", *chairs["lionel"]), seat("ed", "POKORNY", *chairs["ed"]), seat("theo", "LAMB", *chairs["theo"]),
            # Peg's desk, on its step
            P("control_step", "moon_control_step", 11.95, 5.65), P("control_radio", "moon_control_radio", 12, 6.47, 180, y=STEP), seat("peg", "SORRELL", 11.85, 5.55, 12, STEP), P("control_shelf", "moon_control_shelf", 11.72, 6.71, 180, y=1.62),
            P("control_teletype", "moon_control_teletype", 10.45, 6.5, 180, y=STEP), rack("desk", "transmitter", 13.42, 6.55, 180, STEP),
            # West: receivers, the log, the chart table and the coffee
            rack("west_1", "telemetry", 6.39, 1.86, 90), rack("west_2", "receivers", 6.39, 2.43, 90), rack("west_3", "transmitter", 6.39, 3.0, 90),
            P("control_board", "moon_control_board", 6.11, 4.6, 90, y=1.48), paper("control_paper_new", "comm_notes", 6.137, 1.77, 4.6 - .42, 90), paper("control_paper_menu", "menu", 6.137, 1.24, 4.6 - .62, 90),
            P("control_table", "moon_control_table", 7.9, 4.55, 90), P("control_counter", "moon_control_counter", 7.68, 6.61, 180),
            # East: the computer, and the television with three chairs round it
            P("control_computer", "moon_control_computer", 17.49, .12, -90), rack("east_1", "telemetry", 17.54, 1.40, -90), rack("east_2", "receivers", 17.54, 1.97, -90), P("control_printer", "moon_control_printer", 17.53, 3.0, -90), P("control_charts_east", "moon_control_charts", 17.5, 4.2, -90),
            P("control_television", "moon_control_television", 17.38, 5.5, -90), P("control_divider", "moon_control_divider", 14.56, 5.75, 90), P("control_tea_table", "moon_control_tea_table", 16.35, 6.35, 30),
            seat("sam", "ACHTERBERG", 15.6, 4.72, 72), seat("iris", "CALLOWAY", 15.35, 5.5, 94), seat("seven", "", 15.62, 6.22, 112),
            # The observatory: the telescope
            P("control_telescope", "moon_control_telescope", 15, -6, y=0), P("control_stool", "moon_control_observer", 15.95, -7.3, 0), P("control_ladder", "moon_control_ladder", 16.5, -4.6, 48),
            P("control_easel", "moon_control_easel", 13.3, -7.85, 62), paper("control_atlas", "star_atlas", 13.3, 1.012, -7.85, 62, True), P("control_dome_desk", "moon_control_dome_desk", 17.62, -6, -90),
            # The darkroom
            P("control_bench", "moon_control_bench", 17.5, -9.5, -90), P("control_enlarger", "moon_control_enlarger", 16.5, -10.53, 0), P("control_curtain", "moon_control_curtain", 15.81, -8.52, 90),
            # Plates
            P("control_light_table", "moon_control_light_table", 14.95, -10.5), P("control_cabinet", "moon_control_cabinet", 12.63, -10.57), P("control_cabinet_2", "moon_control_cabinet", 13.63, -10.57), P("control_charts_plates", "moon_control_charts", 12.45, -8.95, 90),
            # The study
            P("control_study", "moon_control_study", 17.48, -3.0, -90), P("control_globe", "moon_control_globe", 17.6, -2.43, 0, y=.74), P("control_stool_desk", "moon_control_stool", 16.75, -2.95, 90), P("control_bookcase", "moon_control_bookcase", 16.78, -1.26, 180),
            P("control_optics", "moon_control_optics", 12.42, -3.0, 90), P("control_charts", "moon_control_charts", 12.92, -1.45, 180),
            picture("mosaic", "lunar_mosaic_1962", "USAF LUNAR WALL MOSAIC, 1962", 1.18, 1.017, 13.02, 1.70, -1.1, 180), picture("earth", "earth_1966", "THE EARTH.  LUNAR ORBITER 1, AUGUST 23, 1966", .95, .755, 12.1, 1.72, -3.0, 90),
            picture("copernicus", "copernicus_1966", "COPERNICUS.  LUNAR ORBITER 2, 1966", .74, .875, 12.1, 1.66, -8.95, 90),
            picture("mars", "mars_1965", "MARS.  MARINER 4, JULY 1965", .52, .49, 16.18, 1.62, -1.1, 180), picture("mars_hand", "mars_by_hand_1965", "MARS.  THE FIRST TELEVISION PICTURE, COLORED BY HAND, 1965", .82, .422, 17.1, 1.62, -1.1, 180),
            # Outside
            O("control_dish", "moon_control_dish", 15, 24), O("control_array", "moon_control_array", -31, -10, -105),
            O("control_flood_east", "moon_control_flood", 10.5, 15.5, 200, lit_by_lamp=True), O("control_flood_west", "moon_control_flood", -10.5, 13.5, 150, lit_by_lamp=False),
        ],
        "lights": [
            # Low, because the room's own lamps have a switch: see control_net.gd.
            Lt("control_glow_plot", 12, -.35, 2.2, (3.4, .1), .35, 4.5, LAMP, panel=False), Lt("control_glow_radio", 12, 6.1, 1.6, (1.0, .2), .25, 3.0, LAMP, panel=False), Lt("control_glow_tube", 7.0, 1.0, H - .3, (.6, .3), .22, 5.0, TUBE, panel=False),
            Lt("control_glow_screen", 16.7, 5.5, 1.2, (.3, .3), .2, 3.0, "#cfe0ff", panel=False), Lt("control_glow_table", 7.78, 4.85, 1.3, (.12, .12), .35, 2.6, LAMP, panel=False),
            Lt("control_desk_lamp", 17.55, -2.83, 1.12, (.12, .12), .7, 4.2, LAMP, panel=False), Lt("control_observatory_light", 13.6, -3.0, H, (1.2, .3), .4, 6.0, TUBE), Lt("control_observatory_far", 13.9, -9.4, H, (1.2, .3), .35, 6.0, TUBE),
        ],
    }


def view(name, at, yaw, pitch=0, **k): return {"name": name, "at": [at[0], at[1] if len(at) > 2 else 1.67, at[-1]], "yaw": yaw, "pitch": pitch, **k}
def using(name, node, **k): return view(name, [0, 0], 0, station=f"Generated/Props/{node}/Station", use=True, **k)


VIEWS = [
    view("room", [6.7, .3], 236, -8), view("back", [17.4, 6.6], 55, -8), view("plot", [12, 3.9], 0, -2), view("consoles", [12, 4.2], 0, -22), view("console_west", [10.9, 3.3], 20, -24), view("console_east", [13.1, 3.3], -20, -24), view("radio", [12.1, 5.0], 180, -18), view("west", [9.4, 3.5], 105, -12), view("table", [9.0, 6.0], 40, -18),
    view("tv", [15.0, 4.3], 236, -14), view("computer", [15.4, .9], 262, -6), view("behind", [12.4, .3], 200, -14), view("scope", [13.4, -3.6], -30, 2), view("scope_eye", [14.2, -8.0], 200, 2), view("hall", [15, -1.6], 0, -4), view("hall_back", [13.0, -9.9], 215, -6),
    view("darkroom", [16.2, -8.9], 275, -14), view("enlarger", [16.7, -8.6], 5, -16), view("study", [15.4, -4.4], 235, -14), view("plates", [14.0, -8.4], 0, -14), view("optics", [14.3, -4.4], 65, -14), view("dish", [10, 1.17, 30], -40, 14), view("dish_near", [17.4, 1.2, 27.6], 32, 8), view("array", [-39, 1.17, -8], -75, 4), view("array_near", [-33.6, 1.2, -7.4], -45, 4), view("floods", [0, 1.17, 27], 0, 4),
    using("use_radio", "ControlRadio"), using("use_teletype", "ControlTeletype"), using("use_log", "ControlBoard"), using("use_plot", "ControlPlot"), using("use_dish", "ControlConsoleAntenna"), using("use_eyepiece", "ControlTelescope"),
]
