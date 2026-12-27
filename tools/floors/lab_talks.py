"""The interview room, the observation room behind its glass, and the canteen."""
from lab_kit import *

S = "secret_lab/talks_"
TILE_WALL = "lab_talks_acoustic"


_kit_b = b


def b(w, h, d, *a, r=None, **k):
    """Rounding costs 300 triangles, so only what is thick enough to show it is round."""
    return _kit_b(w, h, d, *a, r=r if r and min(w, h, d) >= 0.045 and r >= 0.01 else None, **k)


def shown(name, *at, **more):
    """A model from tools/secret_lab/talks_models.py, among a prop's boxes. It is only seen: give it a `hit` as well."""
    return made(name, *(at or (0, 0, 0)), kit="lab_talks", **more)


def side_chair(kind="steel_tan", z=0.0, turn=0):
    """A steel-tube chair with a padded seat and back, facing +Z, around its seat's middle."""
    flip = -1 if turn else 1
    return [hit(0.44, 0.47, 0.42, 0, 0, z), hit(0.4, 0.4, 0.04, 0, 0.5, z - 0.22 * flip), *seat(kind, 0, 0, z, turn)]


def interview_table():
    parts = [*shown("table"), hit(2.0, 0.12, 0.9, 0, 0.625, 0), hit(1.86, 0.6, 0.74, 0, 0.03, 0)]
    # The visitor's chair faces the glass. The colonel's faces the visitor.
    visitor = side_chair("steel_brown", 0.95, 180)
    colonel = side_chair("steel_dark", -0.95)
    for x in (-0.24, 0.24):
        visitor += [tube([[x, 0.42, 0.12], [x, 0.63, 0.14], [x, 0.65, 0.05], [x, 0.65, -0.16], [x, 0.44, -0.18]], 0.011, ALUMINUM, z=0.95), b(0.045, 0.022, 0.26, x, 0.652, 0.9, BAKELITE, r=0.01)]
    return prop(parts + visitor + colonel, script=S + "interview", seats=[
        {"at": [0, 0.47, 0.95], "yaw": 180, "size": [0.56, 0.95, 0.56]}, {"at": [0, 0.47, -0.95], "size": [0.56, 0.95, 0.56]}])


def polygraph():
    return prop([*shown("polygraph"), hit(0.48, 0.11, 0.4, 0, 0, 0)], script=S + "polygraph")


def deck():
    return prop([*shown("deck"), hit(0.48, 0.15, 0.42, 0, 0, 0)], script=S + "deck")


# --- Chairs for any visitor. The card with the letter comes from the script.
def low_chair():
    return prop([*shown("low_chair"), hit(0.62, 0.22, 0.6, 0, 0, 0.01), hit(0.62, 0.36, 0.16, 0, 0.22, -0.3)], script=S + "chair", seats=[{"at": [0, 0.23, 0.03], "size": [0.64, 0.6, 0.62]}])


def stool():
    return prop([*shown("stool"), hit(0.36, 0.48, 0.36, 0, 0, 0)], script=S + "chair", seats=[{"at": [0, 0.48, 0], "size": [0.42, 0.6, 0.42]}])


def tall_chair():
    return prop([*shown("tall_chair"), hit(0.4, 0.76, 0.38, 0, 0, 0), hit(0.4, 0.95, 0.05, 0, 0.76, -0.2)], script=S + "chair", seats=[{"at": [0, 0.77, 0.03], "size": [0.44, 1.2, 0.44]}])


def bench():
    return prop([hit(1.15, 0.46, 0.4, 0, 0, 0), *seat("bench_blue")],
                script=S + "chair", seats=[{"at": [-0.28, 0.48, 0], "size": [0.55, 0.6, 0.46]}, {"at": [0.28, 0.48, 0], "size": [0.55, 0.6, 0.46]}])


# --- The observers' room
def booth():
    return prop([*shown("booth"), hit(2.9, 0.035, 0.5, 0, 0.71, 0), hit(0.9, 0.71, 0.42, 0.96, 0, 0), hit(2.86, 0.6, 0.02, 0, 0.1, -0.2), *[hit(0.03, 0.71, 0.44, x, 0, 0) for x in (-1.41, -0.49)]], script=S + "booth")


def recorder():
    return prop([*shown("recorder"), hit(0.6, 0.35, 0.24, 0, 0, 0)], script=S + "recorder")


def typist():
    return prop([*shown("typist"), hit(0.44, 0.17, 0.32, 0, 0, 0)], script=S + "typist")


def swivel():
    return prop([hit(0.44, 0.48, 0.42, 0, 0, 0), *seat("steno_dark")], seats=[{"at": [0, 0.49, 0.02], "size": [0.5, 0.9, 0.5]}])


def tape_rack():
    return prop([*shown("tape_rack"), hit(0.88, 0.05, 0.17, 0, 0, 0), hit(0.88, 0.2, 0.02, 0, 0, -0.075)], script=S + "tapes")


def cabinets():
    """Low steel cabinets with a flat top along the observers' back wall."""
    return prop([*shown("cabinets"), hit(1.73, 0.935, 0.385, 0, 0, 0)])


# --- The canteen
def counter():
    """Sgt. Dell's counter, 3.9 m of it, with a sink let into the top near its right-hand end."""
    left, right, sink, w = -1.97, 1.97, 1.51, 0.34
    return prop([*shown("counter"), *shown("splash", 0, 0.998, -0.326), hit(3.94, 0.7, 0.62, 0, 0, 0), hit(sink - w / 2 - left, 0.2, 0.65, (left + sink - w / 2) / 2, 0.7, 0), hit(right - sink - w / 2, 0.2, 0.65, (right + sink + w / 2) / 2, 0.7, 0),
                 *[hit(w, 0.2, 0.18, sink, 0.7, k * 0.235) for k in (-1, 1)], hit(3.8, 0.13, 0.17, 0, 0.7, 0.4)])


def shelf():
    return prop([*shown("shelf"), hit(2.2, 0.03, 0.26, 0, 0, 0), hit(0.92, 0.12, 0.12, 0.62, 0.03, 0)])


def eating_table():
    return prop([*shown("eating_table"), hit(0.81, 0.045, 1.21, 0, 0.69, 0), hit(0.4, 0.6, 0.6, 0, 0.09, 0), hit(0.3, 0.12, 0.1, 0.05, 0.735, 0)])


def card_table():
    return prop([*shown("card_table"), hit(0.84, 0.035, 0.84, 0, 0.7, 0), hit(0.7, 0.62, 0.7, 0, 0.06, 0)], script=S + "cards")


def cart():
    return prop([*shown("cart"), hit(0.74, 0.02, 0.42, 0, 0.84, 0), hit(0.74, 0.48, 0.42, 0, 0, 0)])


def snackery():
    return prop([*shown("vending"), hit(0.8, 1.78, 0.58, 0, 0, 0)], script=S + "vending")


def cork():
    return prop([b(1.2, 0.74, 0.02, 0, -0.37, 0, "school_cork"), *[b(1.26, 0.03, 0.035, 0, y, 0.006, "walnut", r=0.006) for y in (-0.4, 0.37)], *[b(0.03, 0.74, 0.035, x, -0.37, 0.006, "walnut", r=0.006) for x in (-0.615, 0.615)],
                 *[sph(0.014, 0.014, 0.014, x, y, 0.026, c, 8) for x, y, c in ((-0.42, 0.245, "#a03028 r0.3"), (0.13, 0.215, "#a03028 r0.3"), (0.42, 0.275, "#3f5468 r0.3"))]])


def panels(w, h):
    return prop([b(w, h, 0.03, 0, 0, 0, TILE_WALL), b(w + 0.04, 0.03, 0.04, 0, h, 0.002, ALUMINUM), b(w + 0.04, 0.03, 0.04, 0, -0.03, 0.002, ALUMINUM)])


def clipboard():
    return prop(shown("clipboard"))


def clock():
    return prop(shown("clock", 0, -0.176, 0), script=S + "clock")


def bare(script, **k):
    return prop(k.pop("boxes", []), script=S + script, **k)


PROPS = {
    "lab_talks_table": interview_table(), "lab_talks_polygraph": polygraph(), "lab_talks_deck": deck(), "lab_talks_pendant": bare("pendant"), "lab_talks_glass": bare("glass"),
    "lab_talks_low_chair": low_chair(), "lab_talks_stool": stool(), "lab_talks_tall_chair": tall_chair(), "lab_talks_bench": bench(), "lab_talks_label": bare("label"),
    "lab_talks_panel_long": panels(4.4, 1.2), "lab_talks_clock": clock(),
    "lab_talks_booth": booth(), "lab_talks_recorder": recorder(), "lab_talks_typist": typist(), "lab_talks_swivel": swivel(), "lab_talks_tapes": tape_rack(), "lab_talks_cabinets": cabinets(), "lab_talks_sealed": bare("sealed"), "lab_talks_clipboard": clipboard(),
    "lab_talks_counter": counter(), "lab_talks_shelf": shelf(), "lab_talks_kitchen": bare("kitchen"), "lab_talks_pies": bare("pies", boxes=[hit(0.36, 0.55, 0.3, 0, 0, -0.03)]),
    "lab_talks_fridge": bare("fridge", boxes=[hit(0.74, 1.6, 0.05, 0, 0, -0.3), hit(0.05, 1.6, 0.6, -0.345, 0, -0.03), hit(0.05, 1.6, 0.6, 0.345, 0, -0.03), hit(0.74, 0.54, 0.6, 0, 0, -0.03), hit(0.74, 0.09, 0.6, 0, 1.53, -0.03)]),
    "lab_talks_vending": snackery(), "lab_talks_radio": bare("radio"), "lab_talks_samples": bare("samples"), "lab_talks_cart": cart(), "lab_talks_chess": bare("chess"), "lab_talks_cards": card_table(),
    "lab_talks_eating_table": eating_table(), "lab_talks_chair": prop(side_chair(), seats=[{"at": [0, 0.47, 0.02], "size": [0.5, 0.9, 0.5]}]), "lab_talks_cork": cork(),
}


def place():
    props = []

    def put(id, kind, x, z, yaw=0, y=None, **st):
        props.append(P("talks_" + id, kind if not kind.startswith("+") else "lab_talks_" + kind[1:], x, z, yaw, y, **st))

    def label(id, x, y, z, yaw, words_on, tall, **st):
        put(id, "+label", x, z, yaw, y, words_on=words_on, tall=tall, **st)

    def paper(id, x, y, z, yaw, text, lying=True, **st):
        put(id, "document", x, z, yaw, y, text="lab_talks/" + text, **({} if lying else {"standing": True, "fixed": True}), **st)

    # The interview room: x -1.5 to 4.5, z 10.3 to 15
    tx, tz, top = 0.8, 12.35, 0.745
    put("table", "+table", tx, tz)
    put("polygraph", "+polygraph", tx + 0.7, tz - 0.06, y=top)
    put("deck", "+deck", tx - 0.69, tz - 0.08, y=top)
    put("pendant", "+pendant", tx, tz, y=1.95)
    put("glass", "+glass", 0.8, 10.3)
    paper("colonel_card", tx + 0.02, top + 0.001, tz - 0.4, 180, "colonel_card")
    label("chair_a", 0.8, 1.55, 14.815, 180, "chair_a", 0.2, frame=ALUMINUM)
    put("chair_b", "+low_chair", 1.85, 14.38, 180, letter="B", card=[0, 1.55, -0.434], tilt=0)
    put("chair_c", "+stool", 2.65, 14.5, 180, letter="C", card=[0, 1.55, -0.314], tilt=0)
    put("chair_d", "+tall_chair", 3.4, 14.52, 180, letter="D", card=[0.0, 1.95, -0.294], tilt=0)
    put("chair_e", "+bench", -0.4, 14.5, 180, letter="E", card=[0, 1.55, -0.314], tilt=0)
    label("window", 2.75, 1.62, 10.405, 0, "window", 0.17)
    put("panel_south", "+panel_long", 1.5, 14.835, 180, 1.32)
    put("panel_east", "+panel_long", 4.385, 12.7, -90, 1.32)
    put("panel_west", "+panel_long", -1.385, 12.7, 90, 1.32)
    put("clock", "+clock", 4.37, 12.4, -90, 1.95)
    paper("questions", 4.362, 1.55, 13.35, -90, "questions", lying=False)

    # The observers: x -1.5 to 4.5, z 7.3 to 10.3
    put("booth", "+booth", 0.8, 9.96, 180)
    put("recorder", "+recorder", 1.72, 9.98, 180, top)
    put("typist", "+typist", -0.33, 9.98, 180, top)
    put("sealed", "+sealed", 0.37, 9.8, 172, top)
    put("tapes", "+tapes", 1.62, 7.5, 0, 0.935)
    put("cabinets", "+cabinets", 1.62, 7.6)
    put("seat_a", "+swivel", 0.35, 9.3, -8)
    put("seat_b", "+swivel", 1.6, 9.28, 10)
    label("pool", 1.62, 1.72, 7.405, 0, "pool", 0.72, frame="walnut")
    label("low", 2.62, 1.55, 10.195, 180, "low", 0.16)
    put("log_board", "+clipboard", 0.72, 7.6, 8, 0.935)
    # The clipboard hangs over the end of the cabinets otherwise.
    paper("log", 0.92, 0.943, 7.6, 6, "log")
    props[-2]["at"] = [0.92, 7.6]
    paper("observers", 0.42, 1.55, 7.403, 0, "observers", lying=False)

    # The canteen: x 4.5 to 9, z 1.3 to 7.3. The counter runs down its west wall.
    cz, cx = 3.35, 4.935
    put("counter", "+counter", cx, cz, 90)
    for id, z, x in (("sink", 1.84, 4.91), ("soup", 2.42, 4.9), ("griddle", 3.0, 4.9), ("toaster", 3.55, 4.88), ("urn", 4.06, 4.86), ("trays", 5.04, 4.88)):
        put(id, "+kitchen", x, z, 90, 0.9, machine=id)
    put("pies", "+pies", 4.86, 4.6, 90, 0.9)
    put("bell", "+kitchen", 5.14, 3.72, 90, 0.9, machine="bell")
    put("shelf", "+shelf", 4.735, 2.52, 90, 1.52)
    put("radio", "+radio", 4.75, 3.3, 90, 1.55)
    label("menu", 4.605, 2.42, 2.7, 90, "menu", 0.66, frame=ALUMINUM)
    put("fridge", "+fridge", 4.94, 5.74, 90)
    put("cart", "+cart", 8.66, 6.86, -90)
    put("samples", "+samples", 8.66, 6.86, -90, 0.86)
    paper("guest", 8.895, 1.5, 6.86, -90, "guest", lying=False)
    put("vending", "+vending", 4.91, 6.68, 90)
    put("eating", "+eating_table", 8.5, 4.0)
    for id, x, z, yaw in (("north", 8.5, 3.11, 0), ("south", 8.5, 4.89, 180), ("west", 7.86, 4.0, 90)):
        put("chair_" + id, "+chair", x, z, yaw)
    put("cork", "+cork", 8.888, 4.0, -90, 1.55)
    for id, dz, y in (("hours", -0.42, 1.715), ("roster", 0.13, 1.67), ("chess", 0.42, 1.78)):
        paper("board_" + id, 8.873, y, 4.0 + dz, -90, id, lying=False)
    put("chess", "+chess", 7.62, 7.195, 180, 1.6)
    put("bin", "waste_bin", 8.17, 7.08)
    put("cards", "+cards", 8.44, 1.86, -90)
    put("chair_cards", "+chair", 7.86, 1.86, 90)
    lights = [desk_glow("talks_booth_glow", 0.2, 9.7, 1.25, 0.35, 2.2, "#ff9a78"), desk_glow("talks_counter_glow", 5.0, 3.2, 1.45, 0.4, 2.4)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "interview", "at": [3.4, 1.67, 14.0], "yaw": 58, "pitch": -12},
    {"name": "seat", "at": [0.8, 1.21, 13.26], "yaw": 0, "pitch": -14},
    {"name": "table", "at": [0.8, 1.5, 13.15], "yaw": 0, "pitch": -48},
    {"name": "pens", "at": [1.5, 1.2, 12.75], "yaw": 0, "pitch": -48},
    {"name": "chairs", "at": [0.2, 1.6, 11.6], "yaw": 212, "pitch": -12},
    {"name": "booth", "at": [2.9, 1.67, 8.2], "yaw": 128, "pitch": -14},
    {"name": "through_glass", "at": [0.9, 1.5, 9.35], "yaw": 180, "pitch": -10},
    {"name": "pool", "at": [1.5, 1.6, 9.0], "yaw": 0, "pitch": -8},
    {"name": "transcript", "at": [-0.33, 1.2, 9.6], "yaw": 180, "pitch": -26},
    {"name": "canteen", "at": [8.6, 1.67, 6.9], "yaw": 40, "pitch": -12},
    {"name": "counter", "at": [6.4, 1.6, 3.2], "yaw": 90, "pitch": -14},
    {"name": "counter_north", "at": [5.9, 1.5, 2.7], "yaw": 60, "pitch": -26},
    {"name": "counter_south", "at": [5.75, 1.5, 4.2], "yaw": 95, "pitch": -26},
    {"name": "samples", "at": [8.0, 1.5, 6.86], "yaw": 270, "pitch": -40},
    {"name": "east", "at": [5.7, 1.6, 4.6], "yaw": 298, "pitch": -10},
    {"name": "south_west", "at": [7.4, 1.6, 4.6], "yaw": 122, "pitch": -10},
    {"name": "pies", "at": [5.55, 1.35, 4.6], "yaw": 90, "pitch": -16},
    {"name": "chess", "at": [7.62, 1.55, 6.3], "yaw": 180, "pitch": -5},
    {"name": "cards", "at": [7.85, 1.45, 1.86], "yaw": 270, "pitch": -50},
]
