"""The furniture of the organ builder's workshop on 77, for cathedral_pipes.py. Run cathedral.py, not this.

Tools and pipes are sculpted by tools/cathedral/workshop_models.py.
"""
from cathedral_kit import *

S = "cathedral/pipes_"
DEAL, BENCH = "cathedral_deal", "cathedral_deal_old"


def made(node, x=0, y=0, z=0, yaw=0, turn=None, scale=None, file="tools"):
    return {**model(node, x, y, z, yaw, scale, [node], turn), "scene": f"res://art/models/cathedral_workshop/{file}.glb"}


def legs(w, d, h, mat=BENCH, t=0.08):
    """Four legs, each tapered on its inner sides below the rail."""
    q = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - t / 2), sz * (d / 2 - t / 2)
            q += [b(t, h * 0.28, t, x, h * 0.72, z, mat), b(t * 0.86, h * 0.72, t * 0.86, x + sx * t * 0.07, 0, z + sz * t * 0.07, mat)]
    return q


def pallet_box(long, top, deep):
    """Inside a chest's open front: a row of leathered pallets under the pipes, each with its spring."""
    q = [b(long - 0.06, 0.16, 0.012, 0, top - 0.22, deep / 2 - 0.2, "#6a4c2e r0.95"), b(long - 0.06, 0.008, 0.17, 0, top - 0.23, deep / 2 - 0.11, "#7d5c38 r0.95")]
    n = round((long - 0.14) / 0.058)
    for i in range(n):
        x = -(long - 0.14) / 2 + (long - 0.14) * (i + 0.5) / n
        q += [b(0.034, 0.018, 0.12, x, top - 0.082, deep / 2 - 0.125, "cathedral_deal_pale"), b(0.034, 0.004, 0.12, x, top - 0.064, deep / 2 - 0.125, "#d8c7a2 r0.95")]
        q += [tube([[x, top - 0.215, deep / 2 - 0.17], [x, top - 0.15, deep / 2 - 0.10], [x, top - 0.084, deep / 2 - 0.15]], 0.0016, BRASS, sides=3)]
    return q


# Kind, midi note, place, height and the model of each pipe. The places are those in workshop_models.py.
RACK = [["deep", 33, -1.38, 2.32, "rack_deep"], ["reed", 48, -0.98, 1.75, "rack_reed"], ["wood", 50, -0.60, 1.72, "rack_wood"], ["principal", 55, -0.24, 1.57, "rack_principal"],
    ["flute", 60, 0.16, 1.17, "rack_flute"], ["string", 64, 0.52, 1.22, "rack_string"], ["wood", 62, 0.88, 0.88, "rack_wood_small"], ["principal", 72, 1.22, 0.71, "rack_small"]]


def pipe_rack():
    return prop([hit(3.3, 1.4, 0.34, 0, 0, -0.02)], script=S + "rack", models=[made("rack", file="pipes")])


def tuning():
    q = legs(1.1, 0.5, 0.75, DEAL) + [b(1.1, 0.2, 0.5, 0, 0.75, 0, DEAL, r=0.012), b(1.14, 0.03, 0.54, 0, 0.92, 0, BENCH, r=0.008), hit(1.1, 0.95, 0.5, 0, 0, 0)]
    q += [b(0.03, 0.42, 0.03, side * 0.5, 0.95, -0.06, BENCH) for side in (-1, 1)] + [b(1.03, 0.018, 0.03, 0, 1.24, -0.06, BENCH)]
    q += [b(0.11, 0.006, 0.15, -0.42, 0.95, 0.17, PAPER, turn=[0, 12, 0])]
    return prop(q, script=S + "tuning", models=[made("tuning_knife", 0.32, 0.952, 0.205, 24)])


def casting():
    long, wide = 2.6, 0.62
    q = [s(long + 0.35, 0.08, wide + 0.2, 0, 0.76, 0, BENCH), b(long + 0.1, 0.02, wide + 0.02, 0, 0.838, 0, "#c7bb9c r1"), *legs(long + 0.2, wide + 0.1, 0.76, BENCH, 0.1), b(long, 0.08, 0.06, 0, 0.2, 0, BENCH)]
    q += [b(long + 0.35, 0.05, 0.03, 0, 0.84, side * (wide / 2 + 0.075), BENCH, r=0.005) for side in (-1, 1)] + [b(1.6, 0.025, 0.5, 0.2, 0.26, 0, BENCH)]
    x = -long / 2 - 0.85
    q += [hit(0.9, 0.78, 0.9, x, 0, 0), hit(0.9, 1.0, 0.9, x, 0, 0), cyl(0.68, 0.004, x, 0.912, 0, "#dfe2e6 r0.06 m0.9")]
    q += [b(0.024, 1.24, 0.024, x + sx * 0.44, 0.82, -0.42, IRON) for sx in (-1, 1)]
    models = [made("furnace", x), made("hood", x, 2.0), made("ladle", x - 0.02, 0.945, 0.0), made("trough", long / 2 + 0.3, 0.56, 0)]
    models += [made("ingot", 0.4 + 0.14 * k - 0.4 * i, 0.285, 0, 2 * k - 1) for i in range(3) for k in range(2)]
    return prop(q, script=S + "casting", models=models)


def planing():
    q = [s(2.1, 0.1, 0.72, 0, 0.78, 0, BENCH, r=0.01), *legs(1.9, 0.6, 0.78, BENCH, 0.11), b(1.8, 0.03, 0.5, 0, 0.2, 0, BENCH), b(0.05, 0.1, 0.5, 0.95, 0.86, 0.0, BENCH, r=0.006), hit(2.0, 0.8, 0.7, 0, 0, 0)]
    q += [b(0.03, 0.05, 0.5, side * 0.62, 0.23, 0, BENCH) for side in (-1, 1)] # Blocks the formers rest on
    return prop(q, script=S + "plane", models=[made("mandrels", 0, 0.28, 0)])


def voicing():
    q = legs(2.2, 0.55, 0.62, BENCH, 0.09) + [b(2.2, 0.28, 0.55, 0, 0.6, 0, DEAL, r=0.012), b(2.26, 0.05, 0.6, 0, 0.88, 0, BENCH, r=0.01), b(1.4, 0.05, 0.4, 0, 0.12, 0, BENCH), hit(2.2, 0.92, 0.55, 0, 0, 0)]
    q += [b(0.036, 0.13, 0.036, side * 0.66, 0.0, z, BENCH) for side in (-1, 1) for z in (-0.15, 0.15)]
    # The rack for the player's own pipes, at the right
    q += [b(0.68, 0.04, 0.16, 0.76, 0.93, -0.02, BENCH, r=0.006), b(0.66, 0.02, 0.03, 0.75, 1.2, -0.09, BENCH, r=0.004)] + [b(0.03, 0.3, 0.03, x, 0.93, -0.09, BENCH) for x in (0.44, 1.07)]
    q += [b(0.34, 0.03, 0.05, -0.80, 0.62, 0.29, BENCH)]
    return prop(q, script=S + "voicing", models=[made("jack", 0, 0.93, 0), made("meter", 0.32, 0.93, 0.125), made("keys", -0.80, 0.65, 0.35), made("knife_tray", -0.75, 0.93, 0.04)])


def table():
    q = [s(1.9, 0.045, 0.95, 0, 0.72, 0, BENCH, r=0.01), *legs(1.8, 0.85, 0.72, BENCH, 0.07), b(1.7, 0.09, 0.03, 0, 0.62, 0.4, BENCH), b(1.7, 0.09, 0.03, 0, 0.62, -0.4, BENCH), hit(1.8, 0.7, 0.85, 0, 0, 0)]
    return prop(q, models=[model("basement_mug_white", 0.78, 0.765, -0.20, 120), made("drawings", 0, 0.766, -0.36)])


def glue_bench():
    """Wooden pipes glued up in cramps, a glue pot and the smallest pipe there is, in its tray."""
    q = [s(1.7, 0.06, 0.6, 0, 0.82, 0, BENCH, r=0.01), *legs(1.6, 0.52, 0.82, BENCH, 0.08), b(1.5, 0.03, 0.4, 0, 0.25, 0, BENCH), hit(1.7, 0.85, 0.55, 0, 0, 0)]
    # Four boards becoming a pipe, with a cramp at three places
    q += [b(1.2, 0.012, 0.085, -0.15, y, -0.16, "cathedral_pipes_deal") for y in (0.895, 0.968)] + [b(1.2, 0.061, 0.012, -0.15, 0.907, -0.16 + side * 0.034, "cathedral_pipes_deal") for side in (-1, 1)]
    q += [b(0.09, 0.014, 0.10, x, 0.881, -0.16, "cathedral_deal_pale") for x in (-0.68, 0.38)] + [b(0.03, 0.061, 0.056, -0.70, 0.907, -0.16, "cathedral_oak_loose"), b(0.03, 0.061, 0.056, 0.40, 0.907, -0.16, "cathedral_oak_loose")]
    q += [b(0.24, 0.022, 0.12, -0.5, 0.88, 0.17, "cathedral_oak_loose", r=0.004), b(0.21, 0.004, 0.09, -0.5, 0.8985, 0.17, "#7d1d2a r1")]
    q += [b(0.24, 0.05 + 0.02 * i, 0.18, -0.4 + 0.02 * i, 0.28 + 0.06 * i, 0, [DEAL, "cathedral_deal_pale"][i % 2], r=0.004) for i in range(3)]
    cramps = [made("cramp", x, 0.985, -0.16, 90, scale=1.0) for x in (-0.55, -0.15, 0.25)]
    return prop(q, script=S + "whistle", models=[model("brass_pot_01", 0.65, 0.88, 0.02, 40, 0.5), model("wooden_bucket_01", 0.45, 0.28, 0, 20, 0.62), {**model("dig_brush", 0.40, 0.89, 0.16, 70), "scene": "res://art/models/dig_brush/dig_brush.glb"}, *cramps])


def trestles():
    q = []
    for x in (-1.25, 1.25):
        q += [b(0.08, 0.07, 0.8, x, 0.66, 0, BENCH), prism([[-0.24, 0], [0.24, 0], [0.24, 0.12], [0.125, 0.04], [0, 0.0], [-0.125, 0.04], [-0.24, 0.12]], 0.07, x, 0.73, 0, BENCH, turn=[0, 90, 0]), b(0.05, 0.05, 0.62, x, 0.24, 0, BENCH)]
        q += [b(0.05, 0.7, 0.06, x + sx * 0.09, 0, sz * 0.32, BENCH, turn=[sz * -5, 0, sx * -6]) for sx in (-1, 1) for sz in (-1, 1)]
        q += [b(0.1, 0.012, 0.24, x, 0.785, 0, "#7d1d2a r1")]
    q += [hit(3.9, 1.05, 0.5, 0, 0, 0)]
    return prop(q, script=S + "long", models=[model("basement_can_ochre", 1.72, 0, 0.35, 20), made("rag", 1.25, 0.735, 0.31, 90, scale=0.8)])


def rafters():
    """Beams under the workshop's ceiling, with pipes and boards put up there to be out of the way."""
    q = [b(7.4, 0.2, 0.16, 0, 3.88, z, "cathedral_oak") for z in (-6.0, -3.6, -1.2, 1.2, 3.6, 6.0)] + [b(0.14, 0.12, 15.6, x, 3.98, 0, "cathedral_oak") for x in (-1.9, 1.9)]
    for z in (-3.6, -1.2, 1.2, 3.6):
        q += [b(0.05, 0.5, 0.05, x, 3.4, z, IRON) for x in (0.25, 1.55)] + [b(1.35, 0.05, 0.05, 0.9, 3.4, z, IRON)]
    for i in range(8):
        d, l, z = 0.1 + 0.02 * (i * 5 % 4), 3.0 + 0.45 * (i * 3 % 5), (i * 7 % 5 - 2) * 0.35
        x, y, r = 0.36 + 0.152 * i, 3.45 + d / 2, d / 2
        if i % 3 == 1: # A square pipe of deal, open at both ends
            q += [b(d, 0.012, l, x, y + side * (r - 0.006) - 0.006, z, DEAL) for side in (-1, 1)] + [b(0.012, d - 0.024, l, x + side * (r - 0.006), y - r + 0.012, z, DEAL) for side in (-1, 1)] + [b(d - 0.024, d - 0.024, l - 0.5, x, y - r + 0.012, z, "#3a2a1a r1")]
        else: # Pipe metal, hollow at its ends
            look = ["cathedral_pipes_metal", None, "cathedral_pipes_spotted"][i % 3]
            q += [lathe([[0, 0.25], [r - 0.004, 0.25], [r - 0.004, 0], [r, 0], [r, l], [r - 0.004, l], [r - 0.004, l - 0.25], [0, l - 0.25]], x, y - l / 2, z, look, 14, turn=[90, 0, 0])]
    return prop(q)


def tool_board(kind):
    q = [hit(1.3, 0.8, 0.05, 0, 0, 0.03)]
    if kind == "metal":
        return prop(q, models=[made("board_metal")])
    q += [cyl(0.011, 0.055, x, y, 0.016, "#b98f55 r0.55", turn=[82, 0, 0]) for x, y in ((0.205, 0.520), (0.222, 0.375), (0.268, 0.375), (0.432, 0.375), (0.478, 0.375))]
    return prop(q, models=[made("board_wood"), model("handsaw_wood", 0.15, 0.50, 0.045, 90, 0.8), model("cross_pein_hammer", 0.245, 0.215, 0.045), model("wooden_hammer_01", 0.455, 0.215, 0.045)])


WORKSHOP = {
    "cathedral_pipes_rack": pipe_rack(), "cathedral_pipes_tuning": tuning(), "cathedral_pipes_casting": casting(), "cathedral_pipes_planing": planing(), "cathedral_pipes_voicing": voicing(), "cathedral_pipes_table": table(),
    "cathedral_pipes_glue": glue_bench(), "cathedral_pipes_shelf": prop([hit(1.5, 0.3, 0.24, 0, -0.15, 0.12)], models=[made("trays")]), "cathedral_pipes_trestles": trestles(), "cathedral_pipes_rafters": rafters(),
    "cathedral_pipes_tools_metal": tool_board("metal"), "cathedral_pipes_tools_wood": tool_board("wood"),
    "cathedral_pipes_sconce": prop([cyl(0.024, 0.15, 0, 0.115, 0.15, WAX), lathe([[0, 0], [0.0065, 0.009], [0.005, 0.022], [0, 0.042]], 0, 0.268, 0.15, FLAME, 8)], models=[made("sconce")]),
}
