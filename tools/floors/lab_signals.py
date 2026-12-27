"""The signals room of the secret lab: the receiver, the computer, and Dr. Halasz's corner.

What is printed on the panels, and where, comes from tools/assets/lab_signals.py. The knobs are
put on them by the scripts in game/props/secret_lab/signals_*.gd, and the machines are modeled by
tools/secret_lab/signals_models.py. Change all four together.
"""
from lab_kit import *

SCRIPT = "secret_lab/signals_"
OAK, OAK_DARK = "#8a6238 r0.55", "#5a3c22 r0.5"


def own(name, boxes=(), **k):
    """A prop that is a model from tools/secret_lab/signals_models.py, with what is solid in it as boxes."""
    return prop(list(boxes), models=[{"scene": f"res://art/models/lab_signals/{name}.glb", "at": [0, 0, 0]}], **k)


def console(name, wide, high=1.63, more=()):
    """One length of the long console: knee room, a desk, a slope for knobs and a wall for tubes."""
    return own(name, [hit(wide, 0.73, 0.52, 0, 0, -0.18), hit(wide, 0.05, 0.875, 0, 0.732, 0), hit(wide - 0.05, 0.4, 0.3, 0, 0.78, -0.285), hit(wide, high - 1.18, 0.24, 0, 1.18, -0.32), *more], script=SCRIPT + name)


PROPS = {"lab_signals_net": prop([], script=SCRIPT + "net")}
PROPS["lab_signals_antenna"] = console("antenna", 1.5, 1.2, [hit(0.3, 0.24, 0.18, x, 1.18, -0.29) for x in (-0.52, 0.52)])
PROPS["lab_signals_receiver"], PROPS["lab_signals_recorder"], PROPS["lab_signals_answer"] = console("receiver", 1.6), console("recorder", 0.8), console("answer", 1.2)
PROPS["lab_signals_desk"] = console("desk", 2.2, 1.71, [hit(0.5, 0.46, 0.21, 0.52, 1.2, -0.53)]) # The tube is longer than the console is deep

# The chart and the board: a frame round a flat picture, hung by its middle
def frame(w, h, mat, t=0.035, lamps=False):
    q = [s(w + 0.02, h + 0.02, 0.03, 0, -h / 2 - 0.01, 0.017, DARK)]
    q += [b(w + 2 * t, t, 0.05, 0, h / 2, 0.026, mat, 0.006), b(w + 2 * t, t, 0.05, 0, -h / 2 - t, 0.026, mat, 0.006)]
    q += [b(t, h, 0.05, side * (w + t) / 2, -h / 2, 0.026, mat, 0.006) for side in (-1, 1)]
    if lamps:
        q += [b(w * 0.8, 0.03, 0.05, 0, h / 2 + t + 0.02, 0.1, ALUMINUM, 0.01), b(w * 0.78, 0.004, 0.03, 0, h / 2 + t + 0.016, 0.1, "#f4f0dc g1.2")]
        q += [tube([[x, h / 2 + 0.01, 0.03], [x, h / 2 + 0.06, 0.06], [x, h / 2 + 0.055, 0.1]], 0.006, ALUMINUM) for x in (-w * 0.3, w * 0.3)]
    return q
PROPS["lab_signals_chart"] = prop(frame(2.9, 1.45, ALUMINUM, lamps=True), script=SCRIPT + "chart")
PROPS["lab_signals_board"] = prop(frame(1.7, 0.99, OAK) + [b(1.7, 0.015, 0.07, 0, -0.545, 0.05, OAK, 0.004), b(0.12, 0.03, 0.05, 0.4, -0.53, 0.06, "#3a3a36 r0.9", 0.006),
    b(0.12, 0.012, 0.05, 0.4, -0.5, 0.06, OAK_DARK, 0.004), cyl(0.011, 0.07, -0.2, -0.53, 0.06, "#e8e6da r0.9", turn=[0, 0, 90]), cyl(0.011, 0.05, -0.31, -0.53, 0.065, "#e2a5c4 r0.9", turn=[0, 0, 90])], script=SCRIPT + "chart")
PROPS["lab_signals_clock"] = own("clock", script=SCRIPT + "clock")

# The computer
PROPS["lab_signals_drive"] = own("drive", [hit(0.76, 1.88, 0.7, 0, 0, 0)], script=SCRIPT + "drive")
PROPS["lab_signals_frame"] = own("frame", [hit(0.9, 1.88, 0.7, 0, 0, 0)], script=SCRIPT + "frame")
# The one that opens is a shell with five chassis of valves in it
PROPS["lab_signals_frame_open"] = own("frame_open", [hit(0.9, 1.88, 0.02, 0, 0, -0.34), hit(0.03, 1.88, 0.7, -0.435, 0, 0), hit(0.03, 1.88, 0.7, 0.435, 0, 0), hit(0.9, 0.57, 0.69, 0, 1.31, 0), hit(0.84, 1.3, 0.5, 0, 0, -0.09)], script=SCRIPT + "frame")
PROPS["lab_signals_frame_door"] = own("frame_door") # Hung by the script

# Conduits and a cable ladder overhead, from the computer to the receiver
def ladder(hang):
    q = [b(6.0, 0.06, 0.018, 0, 0, side * 0.23, STEEL) for side in (-1, 1)] + [b(0.03, 0.018, 0.45, -2.85 + i * 0.3, 0.008, 0, STEEL) for i in range(20)]
    q += [tube([[-2.98, 0, 0], [-1, 0.008 * (i % 3), 0.02 * (i % 2)], [1, 0.004 * (i % 2), -0.02 * (i % 3)], [2.98, 0, 0]], 0.014 + 0.004 * (i % 3), ("#26282a r0.7", "#6d6b5e r0.7", "#8a764c r0.7")[i % 3], 0, 0.043, -0.17 + i * 0.045, 6) for i in range(8)]
    return q + [b(0.016, hang, 0.016, x, 0, z, STEEL) for x in (-2.6, 0, 2.6) for z in (-0.25, 0.25)]
PROPS["lab_signals_duct"], PROPS["lab_signals_duct_high"] = prop(ladder(0.64)), prop(ladder(0.18))
drop = [tube([[x, 0, 0], [x, 0.4, 0.01], [x * 0.9, 0.75, 0.0], [x * 0.7, 1.0, 0]], 0.016, ("#26282a r0.7", "#5a5a52 r0.7")[i % 2]) for i, x in enumerate((-0.2, -0.12, -0.04, 0.04, 0.12, 0.2))] + [b(0.5, 0.03, 0.06, 0, y, 0, STEEL) for y in (0.05, 0.55)]
PROPS["lab_signals_drop"] = prop(drop)

# Cards
PROPS["lab_signals_punch"] = own("punch", [hit(1.0, 0.035, 0.61, 0, 0.72, 0), hit(0.94, 0.72, 0.4, 0, 0, -0.08), hit(0.86, 0.455, 0.24, 0, 0.755, -0.165)], script=SCRIPT + "punch")
PROPS["lab_signals_tray_stand"] = own("tray_stand", [hit(0.31, 0.74, 0.45, 0, 0, 0)])
PROPS["lab_signals_tray"] = own("tray", script=SCRIPT + "tray")
PROPS["lab_signals_reader"] = own("reader", [hit(0.76, 0.956, 0.6, 0, 0, 0)], script=SCRIPT + "reader")
PROPS["lab_signals_printer"] = own("printer", [hit(1.16, 1.065, 0.69, 0, 0, 0), *[hit(0.21, 0.14, 0.6, x, 1.065, 0) for x in (-0.465, 0.465)], hit(0.72, 0.14, 0.26, 0, 1.065, -0.19), hit(0.45, 0.3, 0.34, 0, 0, -0.51)], script=SCRIPT + "printer")
PROPS["lab_signals_teleprinter"] = own("teleprinter", [hit(0.46, 0.72, 0.42, 0, 0, 0), hit(0.5, 0.3, 0.48, 0, 0.72, 0)], script=SCRIPT + "teleprinter")

# The tape library: pegs above, boxed reels on edge below
PROPS["lab_signals_library"] = own("library", [hit(1.12, 2.06, 0.06, 0, 0, -0.03), hit(1.14, 0.89, 0.4, 0, 0, 0), *[hit(0.03, 1.05, 0.18, x, 0.89, 0.07) for x in (-0.545, 0.545)], hit(1.12, 0.09, 0.18, 0, 1.93, 0.07)], script=SCRIPT + "library")
PROPS["lab_signals_table"] = own("table", [hit(0.9, 0.75, 0.42, 0, 0, 0)])
PROPS["lab_signals_dictation"] = own("dictation", script=SCRIPT + "dictation")
PROPS["lab_signals_bin"] = own("bin", [hit(0.26, 0.31, 0.26, 0, 0, 0)])

# Dr. Halasz's corner
globe = [cyl(0.42, 0.03, 0, 0, 0, OAK_DARK), lathe([[0.07, 0], [0.05, 0.03], [0.025, 0.06], [0.03, 0.2], [0.045, 0.28], [0.03, 0.38], [0.04, 0.5], [0, 0.5]], 0, 0.03, 0, OAK_DARK), hit(0.5, 1.15, 0.5, 0, 0, 0)]
globe += [tube([[0.3 * math.sin(math.radians(a)), 0.92 - 0.3 * math.cos(math.radians(a)), 0] for a in range(-90, 91, 15)], 0.009, OAK_DARK), cyl(0.03, 0.08, 0, 0.53, 0, OAK_DARK)]
globe += [b(0.045, 0.02, 0.012, 0.318 * math.cos(math.radians(a)), 0.91, 0.318 * math.sin(math.radians(a)), OAK, turn=[0, -a - 90, 0]) for a in range(0, 360, 15)]
PROPS["lab_signals_globe"] = prop(globe, script=SCRIPT + "globe")
arm = [hit(0.84, 0.42, 0.78, 0, 0, 0), hit(0.84, 1.0, 0.16, 0, 0, -0.36), *seat("club_tan")]
arm += made("cardigan", 0.04, 1.025, -0.375, 0, 1.0, tip=(-10, 2)) # A cardigan over its back
arm += made("slippers", -0.05, 0, 0.63, 6) # Slippers
PROPS["lab_signals_armchair"] = prop(arm, seats=[{"at": [0, 0.44, 0.04], "yaw": 0, "size": [0.75, 1.0, 0.75]}])
side = [cyl(0.5, 0.025, 0, 0.54, 0, OAK), cyl(0.44, 0.02, 0, 0.2, 0, OAK), hit(0.42, 0.56, 0.42, 0, 0, 0)] + [cyl(0.03, 0.54, 0.17 * math.cos(a), 0, 0.17 * math.sin(a), OAK_DARK) for a in (0.5, 2.6, 4.7)]
side += [lathe([[0.075, 0], [0.075, 0.012], [0.03, 0.025], [0.014, 0.06], [0.012, 0.34], [0, 0.34]], -0.13, 0.565, -0.1, "brass"), *standing_book(0.24, 0.035, 0.18, 0.02, 0.22, 0.02, "green", "lying"), *standing_book(0.22, 0.03, 0.16, 0.03, 0.255, 0.0, "red", "lying", 14)]
PROPS["lab_signals_side"] = prop(side, script=SCRIPT + "lamp")
PROPS["lab_signals_low"] = own("low", [hit(1.04, 0.702, 0.44, 0, 0, 0)])
PROPS["lab_signals_radio"] = own("radio", script=SCRIPT + "radio")
PROPS["lab_signals_rug"] = prop([b(2.1, 0.01, 1.7, 0, 0, 0, "rug_tan"), b(2.1, 0.011, 0.05, 0, 0, 0.82, "#6b4a30 r0.95"), b(2.1, 0.011, 0.05, 0, 0, -0.82, "#6b4a30 r0.95")])
chair = [hit(0.42, 0.45, 0.42, 0, 0, 0), *seat("steno_tan")]
PROPS["lab_signals_chair"] = prop(chair, seats=[{"at": [0, 0.48, 0.0], "yaw": 0, "size": [0.5, 0.95, 0.5]}])
# A table to work at, with a light box that shows two plates of the same stars in turn
PROPS["lab_signals_work"] = own("work", [hit(1.6, 0.785, 0.86, 0, 0, 0), hit(0.66, 0.16, 0.54, -0.36, 0.785, 0)], script=SCRIPT + "plates")
PROPS["lab_signals_cart"] = own("cart", [hit(0.72, 1.0, 0.42, 0, 0, 0)])
PROPS["lab_signals_poster"] = prop([b(1.32, 0.02, 0.02, 0, y, 0.03, OAK_DARK, 0.006) for y in (0.47, -0.49)], script=SCRIPT + "chart")
PROPS["lab_signals_photo"] = prop(frame(0.78, 0.643, OAK_DARK, 0.028), script=SCRIPT + "chart")
PROPS["lab_signals_strip"] = prop([b(0.045, 0.1, 0.002, x, y, 0.0375, "#d9c98a r0.6", turn=[0, 0, a]) for x, y, a in ((-1.46, 0.07, 40), (1.46, 0.07, -38), (-1.46, -0.17, -40), (1.46, -0.17, 42), (0.0, 0.1, 3))], script=SCRIPT + "chart")
PROPS["lab_signals_pin"] = prop([cyl(0.012, 0.012, 0, 0, 0.006, "#a81f6b r0.4", turn=[90, 0, 0])])


def thrift(boxes):
    """Leaves out roundness too small to see: this room has hundreds of little parts."""
    for q in boxes:
        shape = q.get("shape", "box")
        if shape == "box" and q.get("radius", 1) <= 0.012:
            del q["radius"]
        elif shape == "tube":
            q["sides"] = min(q.get("sides", 8), 6)
        elif shape == "cylinder" and q["size"][0] <= 0.31:
            r, h = q["size"][0] / 2, q["size"][1]
            q.update(shape="lathe", points=[[r, 0], [r, h], [0, h]], sides=8 if r < 0.012 else 14 if r < 0.06 else 20)
    return boxes


for one in PROPS.values():
    thrift(one.get("boxes", []))
for name in ("armchair", "globe", "chair"):
    PROPS["lab_signals_" + name]["lods"] = True


def place():
    West, East = 90, -90 # The way things on these walls face is into the room
    paper = lambda name, text, x, z, yaw=0, y=0.782, **k: P("signals_" + name, "document", x, z, yaw, y, text="lab_signals/" + text, **k)
    pinned = lambda name, text, x, z, yaw, y: paper(name, text, x, z, yaw, y, standing=True)
    props = [
        P("signals_net", "lab_signals_net", -14.8, 5.3, y=1.0),
        # The receiver, along the west wall
        P("signals_antenna", "lab_signals_antenna", -19.41, 6.55, West), P("signals_receiver", "lab_signals_receiver", -19.41, 5.0, West),
        P("signals_recorder", "lab_signals_recorder", -19.41, 3.8, West), P("signals_answer", "lab_signals_answer", -19.41, 2.8, West),
        P("signals_chart", "lab_signals_chart", -19.848, 5.8, West, 2.42, words_for_it=""),
        P("signals_chair_receiver", "lab_signals_chair", -18.25, 5.05, -78), P("signals_chair_desk", "lab_signals_chair", -16.4, 5.05, 14), P("signals_chair_work", "lab_signals_chair", -16.5, 2.62, 196), P("signals_chair_punch", "lab_signals_chair", -10.75, 5.3, 80),
        # The north wall
        P("signals_teleprinter", "lab_signals_teleprinter", -18.6, 1.7), P("signals_work", "lab_signals_work", -16.95, 1.86), P("signals_table", "lab_signals_table", -15.62, 1.64), P("signals_dictation", "lab_signals_dictation", -15.72, 1.62, 6, 0.75),
        P("signals_board", "lab_signals_board", -16.9, 1.402, 0, 1.95, picture="board", size=[1.7, 0.99], glow=0.12, words_for_it="board"),
        P("signals_clock", "lab_signals_clock", -14.5, 1.402, 0, 2.62),
        # The computer
        *[P(f"signals_drive_{i + 1}", "lab_signals_drive", -19.4 + i * 0.78, 8.83, 180, number=i + 1) for i in range(4)],
        P("signals_frame_a", "lab_signals_frame", -16.2, 8.83, 180, seed=1.0), P("signals_frame_b", "lab_signals_frame_open", -15.28, 8.83, 180, seed=2.0, opens=True), P("signals_frame_c", "lab_signals_frame", -14.36, 8.83, 180, seed=5.0),
        P("signals_desk", "lab_signals_desk", -16.4, 6.5, 180), P("signals_bin", "lab_signals_bin", -15.05, 6.35),
        P("signals_duct_a", "lab_signals_duct", -16.7, 8.75, 0, 2.86), P("signals_duct_b", "lab_signals_duct_high", -19.55, 6.2, 90, 3.32),
        P("signals_drop_a", "lab_signals_drop", -17.8, 8.75, 0, 1.88), P("signals_drop_b", "lab_signals_drop", -14.6, 8.75, 0, 1.88),
        # Cards and paper, along the east wall
        P("signals_library", "lab_signals_library", -9.8, 4.25, East), P("signals_punch", "lab_signals_punch", -9.95, 5.4, East),
        P("signals_tray_stand", "lab_signals_tray_stand", -9.86, 6.2, East), P("signals_tray", "lab_signals_tray", -9.86, 6.2, East, 0.74),
        P("signals_reader", "lab_signals_reader", -9.95, 6.85, East), P("signals_printer", "lab_signals_printer", -10.28, 7.98, East),
        P("signals_cart", "lab_signals_cart", -13.3, 8.98, 180),
        P("signals_poster", "lab_signals_poster", -9.597, 5.95, East, 2.32, picture="poster", size=[1.3, 0.94], glow=0.12), P("signals_strip", "lab_signals_strip", -9.572, 6.9, East, 3.08, picture="strip", size=[3.0, 0.293], glow=0.12),
        P("signals_photo", "lab_signals_photo", -11.75, 1.402, 0, 1.78, picture="photo", size=[0.78, 0.643], glow=0.12),
        # Dr. Halasz's corner
        P("signals_rug", "lab_signals_rug", -11.0, 2.78, 0), P("signals_armchair", "lab_signals_armchair", -10.12, 2.3, East), P("signals_side", "lab_signals_side", -9.94, 3.1, East),
        P("signals_low", "lab_signals_low", -11.75, 1.64), P("signals_radio", "lab_signals_radio", -11.92, 1.62, -6, 0.702), P("signals_globe", "lab_signals_globe", -12.85, 1.85, 20),
        # Paper
        paper("how", "how", -18.99, 5.72, 84), paper("heard", "heard", -19.0, 3.72, 97), paper("programs", "programs", -10.02, 7.12, -84, 0.965),
        paper("diary", "diary", -11.42, 1.68, 12, 0.703),
        pinned("fridge", "fridge", -13.35, 1.406, 0, 1.75),
    ]
    lights = [desk_glow("signals_desk_glow", -18.6, 5.4, 2.3, 0.5, 3.6), desk_glow("signals_corner_glow", -10.6, 2.8, 1.6, 0.7, 3.4), desk_glow("signals_cards_glow", -10.6, 6.6, 2.3, 0.35, 3.0, TUBE)]
    return {"props": props, "lights": lights}


def _view(name, x, z, yaw, pitch=-6, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
def _use(node, station="Station", name=None, **k): return {"name": "use_" + (name or node.lower()), "at": [-14, 1.67, 5], "yaw": 0, "pitch": 0, "station": f"Generated/Props/Signals{node}/{station}", "use": True, **k}
VIEWS = [
    _view("enter", -14.4, 1.9, 150, -8), _view("console", -15.6, 4.2, 80, -4), _view("computer", -13.2, 5.4, 122, -5), _view("cards", -13.4, 6.4, 268, -10), _view("corner", -13.2, 4.6, 318, -12),
    _view("north", -16.9, 4.6, 5, -10), _view("across", -10.6, 8.3, 58, -8), _view("close_console", -18.1, 3.4, 105, -16), _view("close_library", -11.2, 4.4, 272, -8), _view("close_drive", -18.9, 7.4, 190, -8),
    _view("work", -16.2, 3.4, 26, -22), _view("close_corner", -12.1, 3.9, 312, -14),
    _use("Antenna", call=["aim", "tower"]), _use("Receiver", call=["show_off", "tower"]), _use("Answer", call=["show_off"]), _use("Desk", "Picture", "tube", call=["show_off", "tower"]), _use("Desk", "Console", "switches"), _use("Punch"), _use("Teleprinter"), _use("Board"),
]
