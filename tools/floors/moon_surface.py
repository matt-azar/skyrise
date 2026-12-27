"""The Moon's surface around the base: what the base looks like from outside, Supper Hill and the
Earthrise, the Earth set, and the things to be found. Most of it is made by game/props/moon/surface_*.gd.
Run moon_base.py, not this.
"""
from moon_kit import *


def scripted(name, **k): return prop([], script=f"moon/surface_{name}", **k)


def director():
    """A folding chair of canvas and wood, from tools/moon/models/outside_things.py."""
    return prop([hit(.6, .46, .46, 0, 0, 0), hit(.6, .5, .06, 0, .45, -.21)], script="moon/surface_director", seats=[{"at": [0, .47, .02], "size": [.6, .9, .6]}])


PROPS = {
    "moon_surface_base": scripted("base"),
    "moon_surface_hill": scripted("hill"),
    "moon_surface_trail": scripted("trail"),
    "moon_surface_set": scripted("set"),
    # The furniture on the set, apart so that it can be sat in.
    "moon_surface_sofa": prop([hit(1.8, .42, .75, 0, 0, -.1), hit(1.8, .75, .22, 0, 0, -.4)], models=[model("sofa_02")], script="moon/surface_dark",
                              seats=[{"at": [-0.36, 0.42, 0.05], "size": [0.72, 0.8, 0.7]}, {"at": [0.36, 0.42, 0.05], "size": [0.72, 0.8, 0.7]}]),
    "moon_surface_lounge": prop([hit(.8, .4, .7, 0, 0, .05), hit(.8, 1.0, .2, 0, 0, -.45)], models=[model("mid_century_lounge_chair")], script="moon/surface_dark",
                                seats=[{"at": [0, 0.42, 0.05], "size": [0.8, 0.9, 0.8]}]),
    "moon_surface_director": director(),
    "moon_surface_well": scripted("well"),
    "moon_surface_house": scripted("house"),
    "moon_surface_hatch": scripted("hatch"),
    "moon_surface_canyon": scripted("canyon"),
    "moon_surface_finds": scripted("finds"),
}
SET = (-123, -80, 225)


def on_set(id, kind, x, z, yaw=0, y=0.0, **k):
    """Something on the Earth set, by the set's own coordinates."""
    a = math.radians(SET[2])
    wx, wz = SET[0] + x * math.cos(a) + z * math.sin(a), SET[1] - x * math.sin(a) + z * math.cos(a)
    return P(id, kind, wx, wz, (SET[2] + yaw) % 360, y=rn(ground(SET[0], SET[1]) + y), **k)


def place():
    props = [
        P("surface_base", "moon_surface_base", 0, 0),
        P("surface_trail", "moon_surface_trail", 0, 0),
        O("surface_hill", "moon_surface_hill", 34, 118),
        O("surface_set", "moon_surface_set", *SET),
        on_set("surface_sofa", "moon_surface_sofa", -1.0, -1.55, 0, 0.06), on_set("surface_lounge", "moon_surface_lounge", 1.9, -1.2, -42, 0.06),
        on_set("surface_director", "moon_surface_director", -0.75, 5.75, 172), on_set("surface_script_chair", "moon_surface_director", -1.65, 5.45, 158), on_set("surface_visitor_chair", "moon_surface_director", 1.35, 5.8, 190),
        O("surface_well", "moon_surface_well", 150, 72),
        O("surface_house", "moon_surface_house", 70, -96),
        O("surface_hatch", "moon_surface_hatch", -9, -27, 0),
        O("surface_canyon", "moon_surface_canyon", 0, -177, 180),
        P("surface_finds", "moon_surface_finds", 0, 0),
    ]
    return {"props": props}


def v(name, x, z, yaw, pitch=0, up=1.67, **k):
    return {"name": name, "at": [x, rn(ground(x, z) + up), z], "yaw": yaw, "pitch": pitch, **k}


def on_view(name, x, z, yaw, pitch=0, up=1.67, **k):
    a = math.radians(SET[2])
    wx, wz = SET[0] + x * math.cos(a) + z * math.sin(a), SET[1] - x * math.sin(a) + z * math.cos(a)
    return {"name": name, "at": [rn(wx), rn(ground(SET[0], SET[1]) + up), rn(wz)], "yaw": SET[2] + yaw, "pitch": pitch, **k}


def moment(t):
    return {"name": f"rise_{t:02d}", "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/SurfaceHill/Pictures", "call": ["show_moment", t]}


VIEWS = [
    v("base_south", -3, 25, 0, 6), v("base_southwest", -31, 22, -55, 4), v("base_west", -34, -4, -90, 4), v("base_north", 4, -30, 180, 5), v("base_northwest", -28, -24, -130, 5),
    v("base_east", 32, -6, 90, 4), v("base_high", -30, 38, -38, -22, 22), v("yard_porch", .5, 21, 0, 0), v("yard_porch_near", 2.8, 15.6, 35, -6), v("yard_from_porch", 0, 11, 180, -6, 2.2), v("yard_supply", 14, 22.6, -25, -6), v("yard_supply_in", 12.6, 16.5, -90, -10), v("yard_aerials", 17.5, 27.5, -115, -2), v("yard_tanks", 8.5, -19.5, -130, 0), v("yard_bank", -23, -16.5, -125, 0), v("yard_dish", 7, 27, -110, 2), v("yard_array", -24, -6, 62, -4), v("yard_ladder", -22.5, 8.5, -45, 0),
    v("yard_paths", -6.5, 11, 115, -14, 2.4), v("yard_pads", -34, 28, 125, -6), v("yard_boulder", 6.8, -92.2, -54, -14), v("base_hull", -12, 10, 20, 14), v("base_30", -4, 41, 0, 0), v("base_30_west", -48, 8, -85, 0), v("base_30_east", 48, 4, 85, 0),
    v("base_port", -13, 11.5, 15, 8), v("base_inside", 0, 0, 180, 0),
    {"name": "port_out", "at": [-10, 1.6, 5.2], "yaw": 180, "pitch": 2}, {"name": "port_lab", "at": [0.6, 1.6, -10], "yaw": 5, "pitch": 0},
    v("hill_up", 26, 96, 200, 6), v("hill_chairs", 30.5, 121.5, -40, -10), v("hill_behind", 34, 113.5, 180, -8), v("hill_near", 35.4, 120.3, 25, -18), v("hill_seventh", 37.9, 120.2, 25, -20, 1.4),
    v("trail", 1, 19, 190, -8),
    on_view("set_film", 0.35, 3.85, 0, -4, 1.42, fov=46), on_view("set_back", 5.5, -6.5, 145, -2), on_view("set_side", -6.5, 1.5, -80, 0), on_view("set_wide", -3.6, 7.8, -22, -2, 2.0), on_view("set_sofa", -0.7, -1.4, 218, -8, 1.2), on_view("set_phone", 0.3, 1.5, 0, -35, 1.5),
    on_view("set_behind", 0.6, 7.2, -4, -8),
    v("well_top", 119, 72, -90, -22), v("well_bottom", 146.4, 74.2, -58, -10), {"name": "well_dark", "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/SurfaceWell/Book", "call": ["show_dark", True]},
    v("house_front", 72.5, -86.5, 12, 6), v("house_far", 50, -78, -48, 2), v("house_through", 70, -92.5, 0, 8),
    v("hatch", -9.6, -25.2, -10, -32), v("canyon", 0, -174.6, 0, -8), v("canyon_side", 7, -183, 40, 2), v("canyon_down", 2, -195, 160, 8),
    v("marker", -3.0, 19.2, 165, -8), v("cairn", 44.2, -45.2, 8, -20), v("wrench", -22, -13.9, 20, -45), v("initials", 24.2, 96.6, 8, -30),
    moment(6), moment(14), moment(22), moment(33), moment(48), moment(58), moment(76), moment(87),
]
